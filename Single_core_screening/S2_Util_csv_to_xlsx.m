function S2_Util_csv_to_xlsx()
    % S2_UTIL_CSV_TO_XLSX
    % source_csv フォルダ内の測線CSVを検知・検証し、試料ごとにXLSXへ集約します。
    %
    % 2026-11-09 の修正
    %   ・列A：1行目はヘッダー、2〜4行目は空白、5行目以降は 0 から 2 刻みの角度（小笠原）
    %   ・文字コード：ファイルごとに UTF-8 かどうかを判定し、UTF-8 でなければ csv_encoding で読む
    %   ・同じ測線番号のファイル（例：-3 と -03）：
    %       中身（5行目以降の列B）が同じ → 別名の写しとみなし、1つだけ使う
    %       中身が違う → 測定時のタイプミスとみなし、最後の測線番号の次の番号を付けて XLSX の右端の列に加える
    %     どちらもログと開始確認ダイアログに表示する
    %   ・同じ名前の XLSX が output_xlsx にあれば、消してから書き出す（古い列が残らないように）
    %   ・5行目以降の空行（列A・列Bとも空）は測定値ではないので除く。除かないと、その行より後ろの
    %     角度が 2° ずつずれる（例：Synthetic_47mm-3.csv の7行目）。除いた行数はログに書く
    %
    %   Ogasawara et al. (2026), DCDA_single_core_screening.
    %   For authorship, license and citation details, see README.md and
    %   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
    %   SPDX-License-Identifier: MIT

    % --- 文字コード設定 ---
    % UTF-8 でない CSV を読むときの文字コード。基本は 'Shift_JIS' (CP932)。
    % UTF-8 の CSV は自動で判定して読むので、ここを変える必要はありません。
    csv_encoding = 'Shift_JIS';

    source_dir = fullfile(pwd, 'source_csv');
    output_dir = fullfile(pwd, 'output_xlsx');

    % 1. source_csv フォルダの確認
    if ~exist(source_dir, 'dir')
        errordlg(sprintf('Folder "%s" not found.', source_dir), 'Folder error');
        return;
    end

    % 2. ファイル一覧の取得と命名規則のチェック
    files = dir(fullfile(source_dir, '*.csv'));
    if isempty(files)
        errordlg('No CSV files in the source_csv folder.', 'No files');
        return;
    end

    % 正規表現で「試料名-測線番号.csv」のパターンを検証（拡張子の大文字・小文字は区別しない）
    pattern = '^(?<sample>.+)-(?<line>\d+)\.csv$';
    sample_names = {};
    line_numbers = [];
    valid_files = {};

    for i = 1:length(files)
        fname = files(i).name;
        match = regexpi(fname, pattern, 'names');
        if isempty(match)
            errordlg(sprintf('This file name does not follow the rule "sample-line.csv":\n%s', fname), 'File name error');
            return;
        end
        sample_names{end+1} = match.sample; %#ok<AGROW>
        line_numbers(end+1) = str2double(match.line); %#ok<AGROW>
        valid_files{end+1} = fname; %#ok<AGROW>
    end

    % 3. 試料ごとに全CSVを読み込み、同じ測線番号のファイルを整理する
    unique_samples = unique(sample_names, 'stable');
    nS = length(unique_samples);
    S = struct('name', unique_samples, 'files', [], 'lines', [], 'records', [], 'enc', [], 'notes', []);

    for s = 1:nS
        idx = find(strcmp(sample_names, unique_samples{s}));
        [lines_s, order] = sort(line_numbers(idx));
        files_s = valid_files(idx(order));

        records = cell(1, length(files_s));
        encs = cell(1, length(files_s));
        blank_notes = {};
        for f = 1:length(files_s)
            [records{f}, encs{f}, nBlank] = read_csv_2cols(fullfile(source_dir, files_s{f}), csv_encoding);
            if nBlank > 0
                blank_notes{end+1} = sprintf('%s: %d blank row(s) removed', files_s{f}, nBlank); %#ok<AGROW>
            end
        end

        [keep, lines_s, notes] = resolve_duplicates(files_s, lines_s, records);
        S(s).files = files_s(keep);
        S(s).lines = lines_s(keep);
        S(s).records = records(keep);
        S(s).enc = encs(keep);
        S(s).notes = [blank_notes, notes];
        % 測線番号の順（右端に加えた測線は最後）に並べ直す
        [S(s).lines, o] = sort(S(s).lines);
        S(s).files = S(s).files(o);  S(s).records = S(s).records(o);  S(s).enc = S(s).enc(o);
    end

    % 4. 試料名と測線数の一覧作成
    summary_text = sprintf('Folder: %s\n\nSamples found:\n', source_dir);
    for s = 1:nS
        summary_text = [summary_text, sprintf('- Sample: %s (lines: %d)\n', S(s).name, length(S(s).files))]; %#ok<AGROW>
        for k = 1:length(S(s).notes)
            summary_text = [summary_text, sprintf('    - %s\n', S(s).notes{k})]; %#ok<AGROW>
        end
        if any(strcmp(S(s).enc, 'UTF-8'))
            summary_text = [summary_text, sprintf('    - read as UTF-8: %s\n', ...
                strjoin(S(s).files(strcmp(S(s).enc, 'UTF-8')), ', '))]; %#ok<AGROW>
        end
    end

    % 5. 実行確認ダイアログ
    choice = questdlg(sprintf('%s\nStart?', summary_text), ...
                      'Start aggregation', 'Start', 'Quit', 'Start');
    if ~strcmp(choice, 'Start')
        disp('Stopped by the user.');
        return;
    end

    % 6. ログファイルの作成
    start_time_str = char(datetime('now', 'Format', 'yyyyMMddHHmmss'));
    log_filename = fullfile(pwd, [start_time_str, '_csv_to_xlsx.txt']);
    log_fid = fopen(log_filename, 'w', 'n', 'UTF-8');
    if log_fid == -1
        errordlg('Could not create the log file.', 'File error');
        return;
    end

    fprintf(log_fid, '========================================\n');
    fprintf(log_fid, 'CSV to XLSX aggregation log\n');
    fprintf(log_fid, 'Start: %s\n', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
    fprintf(log_fid, '========================================\n\n');
    fprintf(log_fid, '%s\n', summary_text);

    % 7. 出力フォルダの作成
    if ~exist(output_dir, 'dir')
        mkdir(output_dir);
    end

    % 8. 試料ごとの集約ループ
    for s = 1:nS
        curr_sample = S(s).name;
        csv_records = S(s).records;
        nL = length(csv_records);
        max_rows = max(cellfun(@(c) size(c, 1), csv_records));

        % 集約マトリクス（セル配列）の構築。列数 = 1 (列A: angle) + 測線数
        xlsx_cells = cell(max_rows, 1 + nL);

        % 1列目（列A）の構築：1行目はヘッダー、2〜4行目は空白、5行目以降は0から2刻みで増える数値
        base_col_a = csv_records{1}(:, 1);
        for r = 1:max_rows
            if r == 1
                % 1行目：元CSVのヘッダー（または 'angle'）を設定
                if ~isempty(base_col_a) && ~isempty(base_col_a{1})
                    xlsx_cells{r, 1} = base_col_a{1};
                else
                    xlsx_cells{r, 1} = 'angle';
                end
            elseif r <= 4
                % 2〜4行目：空白（空文字）
                xlsx_cells{r, 1} = '';
            else
                % 5行目を0として2刻みで数値を直接代入（5行目: 0, 6行目: 2, 7行目: 4, ...）
                xlsx_cells{r, 1} = (r - 5) * 2;
            end
        end

        % 各測線の列B（変位データ）を対応する列に配置
        for f = 1:nL
            col_target = 1 + f;
            file_col_b = csv_records{f}(:, 2);
            for r = 1:length(file_col_b)
                val_str = file_col_b{r};
                num_val = str2double(val_str);
                if ~isnan(num_val) && r >= 5
                    xlsx_cells{r, col_target} = num_val;
                else
                    xlsx_cells{r, col_target} = val_str;
                end
            end
        end

        % XLSXファイルの書き出し（同じ名前のファイルがあれば先に消す。writecell は既存ファイルの
        % 書いた範囲だけを上書きするため、消さないと前回の右端の列や下の行が残る）
        out_filepath = fullfile(output_dir, [curr_sample, '.xlsx']);
        if isfile(out_filepath)
            delete(out_filepath);
        end
        writecell(xlsx_cells, out_filepath);

        % ログファイルへの記録
        save_msg = sprintf('[%s] Saved: %s (lines: %d, max rows: %d)', ...
            char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), out_filepath, nL, max_rows);
        fprintf(log_fid, '%s\n', save_msg);
        fprintf(log_fid, '    Column order: %s\n', strjoin(cellfun(@(fn, ln) sprintf('%s(line %d)', fn, ln), ...
            S(s).files, num2cell(S(s).lines), 'UniformOutput', false), ', '));
        disp(save_msg);

        % 継続確認ダイアログ（最後の試料でなければ表示）
        if s < nS
            next_choice = questdlg(sprintf('Sample "%s" is done.\nContinue with the next sample?', curr_sample), ...
                                   'Continue?', 'Continue', 'Quit', 'Continue');
            if ~strcmp(next_choice, 'Continue')
                fprintf(log_fid, 'Stopped by the user before the last sample.\n');
                break;
            end
        end
    end

    % ログファイルのクローズ
    fprintf(log_fid, '\nEnd: %s\n', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
    fclose(log_fid);

    msgbox(sprintf('Aggregation finished.\nOutput folder: %s\nLog: %s', output_dir, log_filename), 'Done');
end

% ===== ローカル関数 =====
function [cols, enc, nBlank] = read_csv_2cols(fpath, fallback_enc)
    % CSV を読み、各行の第1・第2フィールドを返す（行数 x 2 の cell）。
    % バイト列が UTF-8 として正しければ UTF-8、そうでなければ fallback_enc（Shift_JIS）で読む。
    % 5行目以降の空行（両方のフィールドが空）は除き、その数を nBlank に返す。
    fid = fopen(fpath, 'r');
    if fid == -1
        error('aggregate:read', 'Cannot open the file: %s', fpath);
    end
    raw = fread(fid, Inf, '*uint8')';
    fclose(fid);
    if numel(raw) >= 3 && isequal(raw(1:3), uint8([239 187 191]))   % UTF-8 の BOM
        raw = raw(4:end);
    end
    enc = fallback_enc;
    if all(raw < 128)
        enc = 'ASCII';                        % 英数字だけなら、どちらで読んでも同じ
        txt = char(raw);
    else
        u = native2unicode(raw, 'UTF-8');
        if isequal(unicode2native(u, 'UTF-8'), raw)   % 往復して元に戻れば正しい UTF-8
            enc = 'UTF-8';
            txt = u;
        else
            txt = native2unicode(raw, fallback_enc);
        end
    end
    lines_data = regexp(txt, '\r\n|\n|\r', 'split');
    if ~isempty(lines_data) && isempty(lines_data{end})
        lines_data(end) = [];                 % 最後の改行のあとの空行
    end
    cols = cell(length(lines_data), 2);
    for r = 1:length(lines_data)
        parts = strsplit(lines_data{r}, ',');
        if length(parts) >= 1, cols{r, 1} = strtrim(parts{1}); end
        if length(parts) >= 2, cols{r, 2} = strtrim(parts{2}); end
    end
    blank = cellfun(@isempty, cols(:, 1)) & cellfun(@isempty, cols(:, 2));
    blank(1:min(4, end)) = false;             % 1〜4行目（ヘッダー）は残す
    nBlank = sum(blank);
    cols(blank, :) = [];
end

function [keep, lines, notes] = resolve_duplicates(files, lines, records)
    % 同じ測線番号のファイルを整理する。
    %   中身（5行目以降の列B）が同じ → 写しとみなし、1つだけ残す
    %   中身が違う → 最後の測線番号の次の番号を付けて残す（XLSX の右端の列になる）
    %   基準として番号どおりに残すのは、番号に先頭の 0 が無いファイル（例：-3）。無ければ名前順で最初のもの
    keep = true(1, length(files));
    notes = {};
    next_line = max(lines);
    for ln = unique(lines)
        idx = find(lines == ln);
        if numel(idx) < 2, continue, end
        canon = idx(1);
        for i = idx
            tok = regexpi(files{i}, '-(\d+)\.csv$', 'tokens', 'once');
            if strcmp(tok{1}, num2str(ln)), canon = i; break, end
        end
        base = data_of(records{canon});
        added = {};
        for i = idx(idx ~= canon)
            if isequal(data_of(records{i}), base)
                keep(i) = false;
                notes{end+1} = sprintf('%s has the same data as %s: not used (treated as a copy)', files{i}, files{canon}); %#ok<AGROW>
            else
                % 中身が同じ写しどうしを二重に加えない
                dup = false;
                for j = 1:length(added)
                    if isequal(data_of(records{i}), data_of(records{added{j}})), dup = true; break, end
                end
                if dup
                    keep(i) = false;
                    notes{end+1} = sprintf('%s has the same data as a line already added: not used', files{i}); %#ok<AGROW>
                else
                    next_line = next_line + 1;
                    lines(i) = next_line;
                    added{end+1} = i; %#ok<AGROW>
                    notes{end+1} = sprintf(['%s has the same line number as %s but different data: added as line %d in the last column' ...
                        ' (possible typing error at measurement)'], files{i}, files{canon}, next_line); %#ok<AGROW>
                end
            end
        end
    end
end

function d = data_of(cols)
    % 比較に使う中身：5行目以降の列B（文字のまま）
    if size(cols, 1) >= 5, d = cols(5:end, 2); else, d = {}; end
end
