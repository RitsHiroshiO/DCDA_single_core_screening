function S2_Main_screening(workDir)
%S2_MAIN_SCREENING DCDA 測定データの1次スクリーニング（対話版、自習用）
%   本ソフトは測線の除外を自動判定しない。人が判定し、その根拠と除外前後の結果を記録する。
%
%   S2_Main_screening          % 現在のフォルダーの *.xlsx（1ファイル = 1コア）を処理
%   S2_Main_screening(folder)  % 指定フォルダーの *.xlsx を処理
%
%   モード:
%     SectionsExcluded.mat が無い -> スクリーニング（対話）モード: 測線の除外を繰り返し選び、
%                                    結果を SectionsExcluded.mat に保存する
%     SectionsExcluded.mat が有る -> 保存済みの判定を再適用するモード: 人が以前に下した判定（除外測線、
%                                    理由、判定者、日付）を読み、同じ判定で再計算する（対話なし）
%   SectionsExcludedmima2.mat（美間君の選択）が同じフォルダーにあれば、各コアの確定後に
%   自分の選択と美間君の選択を並べて表示する（自習用の答え合わせ）。
%
%   中断の方法:
%     ・操作ダイアログの [Quit] を押す（ダイアログを閉じても同じ）
%     ・作業フォルダーに STOP という名前のファイル（中身は空でよい）を置く（次の処理の前に止まる）
%     どちらの場合も、確定済みのコアの結果を保存してから終了する（除外測線は SectionsExcluded_partial.mat）。
%
%   出力先:
%     実行のたびに作業フォルダーの下に ScreeningResultsYYYYMMDDhhmm フォルダーを作り、PNG、ログ、
%     SectionsExcluded.mat、Results.mat などの出力をすべてそこに書き出す。
%     保存済みの判定を再適用するときは、そのフォルダーの SectionsExcluded.mat を作業フォルダーに写す。
%
%   図3（残差の極座標図）のあと、スクリーニングモードでは [OK to proceed] / [Quit] のダイアログを出す
%   （P.pauseResidual = false で出さない）。[Quit] ではそのコアまでの結果を保存して終了する。
%
%   ログの最後には S2_Screening_Log_Appendix.md（略号・判断基準・参考文献の説明）を自動で付ける。
%   このファイルは本スクリプトと同じフォルダーに置く。
%
%   必要な関数ファイル（同じフォルダーに置く）:
%     S2_params, S2_Sub_read_core, S2_Sub_fit_core, S2_Sub_load_exclusions,
%     S2_Sub_section_table, S2_Sub_plot_core, S2_Sub_plot_stack, S2_Sub_residual_figs, S2_Sub_stack, S2_Sub_sine_params
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

if nargin < 1 || isempty(workDir), workDir = pwd; end
oldDir  = cd(workDir);
cleanup = onCleanup(@() cd(oldDir));
close all;
P = S2_params();

% --- 出力フォルダー（実行のたびに新しく作る。同じ分に2回実行したときは _2, _3 … を付ける） ---
outName = ['ScreeningResults' char(datetime('now', 'Format', 'yyyyMMddHHmm'))];
outDir  = fullfile(workDir, outName);  n = 1;
while isfolder(outDir), n = n + 1; outDir = fullfile(workDir, sprintf('%s_%d', outName, n)); end
mkdir(outDir);
fprintf('Output folder: %s\n', outDir);

% --- 解析対象ファイルの一覧 ---
files = dir('*.xlsx');
files = files(~startsWith({files.name}, P.skipPrefix, 'IgnoreCase', true));
if isempty(files), error('No core data (*.xlsx) in %s', workDir); end
names = string(erase({files.name}, '.xlsx'));
nCore = numel(files);

% --- モードの判定と除外測線ファイルの読み込み ---
isScreening = ~isfile(P.myExclFile);
saved = table();                                   % 保存済みの判定（理由・判定者・日付があれば使う）
if ~isScreening
    MyEX = S2_Sub_load_exclusions(P.myExclFile, names);
    S0 = load(P.myExclFile);  f0 = fieldnames(S0);
    if istable(S0.(f0{1})), saved = S0.(f0{1}); end
end
% 判定者の名前（スクリーニングモードで未設定なら入力を求める）
operator = P.operator;
if isScreening && isempty(operator)
    a = inputdlg('Name of the person who judges the sections:', 'Operator', [1 50]);
    if ~isempty(a), operator = strtrim(a{1}); end
end
if isempty(operator), operator = 'not given'; end
dateStr = char(datetime('now', 'Format', 'yyyy-MM-dd'));
hasRef = isfile(P.refExclFile);
if hasRef, RefEX = S2_Sub_load_exclusions(P.refExclFile, names); end
fprintf('%d cores | mode: %s | reference %s: %s\n', nCore, ...
    ifelse(isScreening, 'screening (interactive)', 'reapply saved decisions (SectionsExcluded.mat)'), ...
    P.refExclFile, ifelse(hasRef, 'found', 'not found'));

residDir = fullfile(outDir, ['For_Residual_Analysis_' char(datetime('now', 'Format', 'yyyyMMdd'))]);
if ~isfolder(residDir), mkdir(residDir); end
logFile = fullfile(outDir, 'Screening_Log.md');
logFID  = fopen(logFile, 'w', 'n', 'UTF-8');
fprintf(logFID, ['# DCDA First Screening Log\n\n' ...
    '**This software does not decide which sections to exclude. The user decides, and the software records ' ...
    'the reasons and the results before and after each exclusion.**\n\n' ...
    '- Date: %s\n- Folder: `%s`\n- Output folder: `%s`\n- Cores: %d\n- Mode: %s\n- Operator: %s\n\n'], ...
    char(datetime('now')), workDir, outDir, nCore, ifelse(isScreening, 'screening (interactive)', ...
    'reapply saved decisions'), operator);

Summary  = table();
Excluded = cell(nCore, 1);  Reason = strings(nCore, 1);  Judge = strings(nCore, 1);  JDate = strings(nCore, 1);
Results  = struct('name', cell(nCore, 1), 'R', []);

% --- コアごとの処理 ---
nDone = 0;  quitReq = false;  stopAfter = false;
if isfile('STOP'), delete('STOP'); end
for b = 1:nCore
    core = S2_Sub_read_core(files(b).name, P);
    fprintf('\n===== Core %d/%d: %s (%d sections) =====\n', b, nCore, core.name, core.nSec);
    fprintf(logFID, '## Core %d: %s\n\n', b, core.name);
    excl = false(1, core.nSec);  why = strings(0);
    if ~isScreening, excl(MyEX{b}(MyEX{b} <= core.nSec)) = true; end

    for it = 1:99
        R   = S2_Sub_fit_core(core, excl, P);
        fig = S2_Sub_plot_core(core, R, P, sprintf('%s - iteration %d', core.name, it));
        png = sprintf('%s_iter%d.png', core.name, it);
        exportgraphics(fig, fullfile(outDir, png), 'Resolution', 150);
        [Ltxt, rowSec] = S2_Sub_section_table(R, 'txt');
        fig2 = S2_Sub_plot_stack(core, R, P, sprintf('%s - iteration %d: weighted stack', core.name, it));
        png2 = sprintf('%s_iter%d_stack.png', core.name, it);
        exportgraphics(fig2, fullfile(outDir, png2), 'Resolution', 150);
        fprintf('%s\n', Ltxt{:});

        if isfile('STOP')
            action = 'quit';  newEx = [];
        elseif ~isScreening
            action = ['Saved decisions reapplied: ' saved_text(saved, core.name)];  newEx = [];
        else
            [action, newEx, reason] = ask_user(core, R, Ltxt, rowSec, P.posDlg);
            if ~isempty(reason), why(end+1) = string(reason); action = [action ' Reason: ' reason]; end %#ok<AGROW>
        end
        close([fig fig2]);
        if strcmp(action, 'quit'), quitReq = true; break, end
        log_iteration(logFID, it, png, png2, R, action);
        if isempty(newEx), break, end
        excl(newEx) = true;
    end
    if quitReq
        fprintf(logFID, '**Stopped by user before finishing core %s.**\n\n', core.name);
        fprintf('\n>>> Stopped. Results of %d finished core(s) are saved.\n', nDone);
        break
    end
    if contains(action, 'discarded'), excl(:) = true; R = S2_Sub_fit_core(core, excl, P); end

    % 自分の選択と美間君の選択の比較（自習用）
    if hasRef
        refEx = false(1, core.nSec);  refEx(RefEX{b}(RefEX{b} <= core.nSec)) = true;
        Rref  = S2_Sub_fit_core(core, refEx, P);
        cmp = sprintf(['Comparison | yours: excluded [%s], Pass %d, dSig median (Pass) %.1f MPa | ' ...
            'Mima: excluded [%s], Pass %d, dSig median (Pass) %.1f MPa'], num2str(find(excl)), ...
            sum(R.pass), R.stat.Pass.dSigMedian, num2str(find(refEx)), sum(Rref.pass), Rref.stat.Pass.dSigMedian);
        fprintf('%s\n', cmp);
        fprintf(logFID, '**%s**\n\n', cmp);
    end

    % 図3: ロバスト・フィット残差の極座標図（表示した測線 = 確定時の Active 測線）と判定材料
    use = find(R.status == "Active");
    if ~isempty(use)
        note = '';
        if any(excl), note = sprintf('Sections not shown (excluded by the user): %s', num2str(find(excl))); end
        [f3, RS] = S2_Sub_residual_figs(R.mdl, use, P, core.name, note, P.lang);
        png3 = {sprintf('%s_residual_all.png', core.name), sprintf('%s_residual_sections.png', core.name)};
        exportgraphics(f3(1), fullfile(outDir, png3{1}), 'Resolution', 150);
        exportgraphics(f3(2), fullfile(outDir, png3{2}), 'Resolution', 150);
        % 保存のあとで画面に並べる（図3b = 左の広い場所、図3a = 右上、ダイアログ = 右下）
        S2_Sub_arrange_figures(f3(2), 'left');
        S2_Sub_arrange_figures(f3(1), 'topright');
        % 図3を見てから次へ進む（スクリーニングモードのみ。図は表示したまま拡大・移動できる）
        if isScreening && P.pauseResidual && ~ask_proceed(core.name, P.posDlg)
            stopAfter = true;
        end
        close(f3(isvalid(f3)));
        log_residual(logFID, png3, RS, excl, why, saved_text(saved, core.name), isScreening, operator, dateStr);
    end

    mdl = R.mdl;  coreName = core.name;
    save(fullfile(residDir, ['Residual_' core.name '.mat']), 'mdl', 'coreName');
    Excluded{b}       = find(excl);
    Reason(b) = strjoin(why, ' | ');  Judge(b) = operator;  JDate(b) = dateStr;
    Results(b).name   = core.name;
    Results(b).R      = rmfield(R, 'mdl');
    Summary           = [Summary; R.row]; %#ok<AGROW>
    fprintf(logFID, '---\n\n');
    nDone = b;
    if stopAfter && b < nCore
        quitReq = true;
        fprintf(logFID, '**Stopped by user after core %s (residual check).**\n\n', core.name);
        fprintf('\n>>> Stopped. Results of %d finished core(s) are saved.\n', nDone);
        break
    end
end

% --- 保存 ---
% ログの最後に、略号・判断基準・参考文献の説明（S2_Screening_Log_Appendix.md）を付ける
appendix = fullfile(fileparts(mfilename('fullpath')), 'S2_Screening_Log_Appendix.md');
if isfile(appendix)
    fprintf(logFID, '%s', fileread(appendix, 'Encoding', 'UTF-8'));
else
    fprintf('Note: %s was not found; the log has no appendix.\n', appendix);
end
fclose(logFID);
Results = Results(1:nDone);
if isScreening
    Excl = table(names(1:nDone)', Excluded(1:nDone), Reason(1:nDone), Judge(1:nDone), JDate(1:nDone), ...
        'VariableNames', {'CoreName', 'Excluded', 'Reason', 'Operator', 'Date'});
    if quitReq
        save(fullfile(outDir, 'SectionsExcluded_partial.mat'), 'Excl');
    else
        save(fullfile(outDir, P.myExclFile), 'Excl');
        fprintf('To reapply these decisions later, copy %s to %s\n', fullfile(outDir, P.myExclFile), workDir);
    end
end
if isfile('STOP'), delete('STOP'); end
save(fullfile(outDir, 'Results.mat'), 'Results', 'Summary', 'P');
if nDone > 0, writetable(Summary, fullfile(outDir, 'Results_summary.xlsx')); disp(Summary); end
docFile = fullfile(outDir, 'Screening_Log.docx');
if system(sprintf('pandoc "%s" --resource-path="%s" -o "%s"', logFile, outDir, docFile)) == 0
    fprintf('Screening_Log.docx was created.\n');
else
    fprintf('Pandoc was not found. Open Screening_Log.md instead.\n');
end

fprintf('All output files are in %s\n', outDir);
end

% ===== ローカル関数 =====
function ok = ask_proceed(name, pos)
% 図3（残差の極座標図）を見てから進むためのダイアログ（モーダルではないので、表示中も図を拡大・移動できる）
%   [OK to proceed] -> true、[Quit] またはダイアログを閉じる -> false
d = figure('Name', ['Residuals: ' name], 'NumberTitle', 'off', 'MenuBar', 'none', 'ToolBar', 'none', ...
    'Units', 'normalized', 'Position', [pos(1) pos(2) pos(3) 0.14], 'Color', [0.94 0.94 0.94], ...
    'CloseRequestFcn', @(h, ~) on_proceed(h, 'quit'));
uicontrol(d, 'Style', 'text', 'Units', 'normalized', 'Position', [0.02 0.50 0.96 0.44], 'FontSize', 11, ...
    'HorizontalAlignment', 'left', 'String', sprintf(['%s: check the residual polar plots (Fig. 3a and 3b). ' ...
    'Press [OK to proceed] for the next core, or [Quit] to save the results so far and stop.'], name));
uicontrol(d, 'Style', 'pushbutton', 'Units', 'normalized', 'Position', [0.30 0.08 0.30 0.32], ...
    'String', 'OK to proceed', 'FontSize', 11, 'Callback', @(~, ~) on_proceed(d, 'ok'));
uicontrol(d, 'Style', 'pushbutton', 'Units', 'normalized', 'Position', [0.66 0.08 0.30 0.32], ...
    'String', 'Quit', 'FontSize', 11, 'Callback', @(~, ~) on_proceed(d, 'quit'));
S2_Sub_arrange_figures(d, 'bottomright');   % 図3aの下（図を隠さない位置）
figure(d);                                  % 図3の手前に出す
uiwait(d);
if ~isvalid(d), ok = false; return, end
ok = strcmp(getappdata(d, 'choice'), 'ok');
delete(d);
end

function on_proceed(d, code)
setappdata(d, 'choice', code);
uiresume(d);
end

function [action, newEx, reason] = ask_user(core, R, lines, rowSec, pos)
% 操作ダイアログ（モーダルではないので、表示中も図1・図2を拡大・移動して観察できる）
%   結果表の測線の行をクリックで選び（Ctrl+クリックで複数）、[Exclude selected] を押すと除外する
newEx = [];  reason = '';
act = find(R.status == "Active");
d = figure('Name', ['Screening: ' core.name], 'NumberTitle', 'off', 'MenuBar', 'none', 'ToolBar', 'none', ...
    'Units', 'normalized', 'Position', pos, 'Color', [0.94 0.94 0.94], ...
    'CloseRequestFcn', @(h, ~) on_button(h, 'quit', [], [], [], []));
uicontrol(d, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 0.93 0.98 0.06], 'FontSize', 11, ...
    'HorizontalAlignment', 'left', 'String', ...
    'To exclude: click the row(s) of the section(s) (Ctrl+click for several), then press [Exclude selected].');
hl = uicontrol(d, 'Style', 'listbox', 'Units', 'normalized', 'Position', [0.01 0.12 0.98 0.80], ...
    'String', lines, 'FontName', get(0, 'FixedWidthFontName'), 'FontSize', 10, 'Max', 2, 'Min', 0, 'Value', []);
hm = uicontrol(d, 'Style', 'text', 'Units', 'normalized', 'Position', [0.01 0.01 0.30 0.09], 'FontSize', 10, ...
    'HorizontalAlignment', 'left', 'ForegroundColor', [0.8 0 0], 'String', '');
labels = {'Accept', 'Exclude selected', 'Discard core', 'Quit'};
codes  = {'accept', 'exclude', 'discard', 'quit'};
for i = 1:4
    uicontrol(d, 'Style', 'pushbutton', 'Units', 'normalized', 'Position', [0.32 + 0.17*(i - 1) 0.02 0.16 0.08], ...
        'String', labels{i}, 'FontSize', 11, 'Callback', @(~, ~) on_button(d, codes{i}, hl, hm, rowSec, act));
end
uiwait(d);
if ~isvalid(d), action = 'quit'; return, end
choice = getappdata(d, 'choice');
if strcmp(choice, 'exclude'), newEx = getappdata(d, 'newEx'); end
delete(d);
switch choice
    case 'exclude'
        action = sprintf('User excluded section(s) %s.', num2str(newEx));
        reason = ask_reason(sprintf('Reason for excluding section(s) %s', num2str(newEx)), auto_reason(R, newEx));
    case 'discard'
        action = 'Entire core discarded by user.';
        reason = ask_reason('Reason for discarding the whole core', 'visual judgement');
    case 'quit',    action = 'quit';
    otherwise,      action = 'Accepted.';
end
end

function on_button(d, code, hl, hm, rowSec, act)
% ボタンとウィンドウを閉じる操作の共通処理。Exclude では選んだ行を測線番号に直し、Active の測線だけを残す
if strcmp(code, 'exclude')
    k = rowSec(get(hl, 'Value'));
    k = unique(k(ismember(k, act)))';
    if isempty(k)
        set(hm, 'String', 'No active section row is selected.');
        return
    end
    setappdata(d, 'newEx', k);
end
setappdata(d, 'choice', code);
uiresume(d);
end

function reason = ask_reason(prompt, default)
% 除外の理由を入力させる（初期値 = 該当した基準。目視による判断ならそう書き換える）
a = inputdlg({[prompt ' (edit if needed; e.g. "visual judgement: chipped edge")']}, 'Reason', [3 90], {default});
if isempty(a), reason = default; else, reason = strtrim(strjoin(cellstr(a{1}), ' ')); end
end

function txt = auto_reason(R, ks)
% 選んだ測線が該当した基準を文にする（どれにも該当しなければ「目視による判断」）
parts = strings(1, numel(ks));
for i = 1:numel(ks)
    k = ks(i);  c = {};
    if R.R2(k) < R.crit(1), c{end+1} = sprintf('Adj. R2 %.2f < %.2f', R.R2(k), R.crit(1)); end %#ok<AGROW>
    dP = R.phiAl(k) - R.phiMed;
    if abs(dP) > R.crit(2), c{end+1} = sprintf('|dPhi| %.0f > %g deg', abs(dP), R.crit(2)); end %#ok<AGROW>
    if R.lowAmp(k), c{end+1} = 'low amplitude (LowAmp)'; end %#ok<AGROW>
    if isempty(c), c = {'visual judgement'}; end
    parts(i) = sprintf('Sec %d: %s', k, strjoin(c, ', '));
end
txt = char(strjoin(parts, '; '));
end

function txt = saved_text(saved, name)
% 保存済みの判定（除外測線・理由・判定者・日付）を1行にする
txt = '';
if isempty(saved) || ~ismember('Reason', saved.Properties.VariableNames), return, end
i = find(strcmpi(string(saved.CoreName), name), 1);
if isempty(i), return, end
txt = sprintf('excluded [%s] by %s on %s; reason: %s', num2str(saved.Excluded{i}), saved.Operator(i), ...
    saved.Date(i), saved.Reason(i));
end

function log_residual(fid, png3, RS, excl, why, savedTxt, isScreening, operator, dateStr)
% 図3の2枚、表示しなかった測線と理由、重みの小さい点のロール角、180°対の集中の判定をログに書く
fprintf(fid, '### Fig. 3: robust-fit residuals (polar plots)\n\n![](%s)\n\n![](%s)\n\n', png3{1}, png3{2});
if any(excl)
    if isScreening
        fprintf(fid, '- Sections not shown (excluded by the user): %s. Judged by %s on %s. Reason: %s\n', ...
            num2str(find(excl)), operator, dateStr, char(strjoin(why, ' | ')));
    else
        fprintf(fid, '- Sections not shown (saved decision reapplied): %s\n', savedTxt);
    end
end
L = RS.lowList;
fprintf(fid, '- Points with robust weight < 0.05: %d\n', height(L));
for k = unique(L.Section)'
    fprintf(fid, '    - Sec %d: roll angles %s deg\n', k, num2str(L.RollAngle_deg(L.Section == k)'));
end
for C = RS.cluster([RS.cluster.found])                % 測線ごとの 180°対の集中（v5）
    fprintf(fid, ['- Sec %d: %d of %d low-weight points lie at roll angles %s and %s deg (180 deg apart, ' ...
        'i.e. the same diameter): **possible local feature on the core surface (check the core photograph ' ...
        'at these roll angles)**. Not excluded automatically.\n'], C.sec, C.n, C.nAll, C.range1, C.range2);
end
fprintf(fid, '\n');
end

function log_iteration(fid, it, png, png2, R, action)
% 1回分の結果を Markdown ログに書く（図1、図2、Stack・Active・Pass、phi_med、美間基準、測線ごとの表、操作の順）
Lmd = S2_Sub_section_table(R, 'md');
fprintf(fid, '### Iteration %d\n\n![](%s)\n\n![](%s)\n\n', it, png, png2);
fprintf(fid, '%s\n', Lmd{:});
fprintf(fid, '\n- Action: %s\n\n', action);
end

function out = ifelse(cond, a, b)
if cond, out = a; else, out = b; end
end
