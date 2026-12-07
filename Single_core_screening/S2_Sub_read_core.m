function core = S2_Sub_read_core(fname, P)
%S2_SUB_READ_CORE 1コア分の Excel ファイルを読み、角度ベクトルと測線ごとの影の幅を返す
%   1列目 = 回転角（0, 2, ..., 358 deg の 180 点）、2列目以降 = 各測線の影の幅 [mm]
%   異常値（P.dMin 以下、または中央値 + P.dMaxAboveMedian 以上）は NaN に置き換える
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

raw = readmatrix(fname);                       % 文字列のヘッダー行は NaN になる
i0  = find(raw(:, 1) == 0, 1, 'first');        % 0 deg の行
if isempty(i0) || i0 + 179 > size(raw, 1)
    error('dcda:read', '%s: 180 rows starting at 0 deg were not found.', fname);
end
rows = i0:(i0 + 179);
D    = raw(rows, 2:end);
last = find(any(~isnan(D), 1), 1, 'last');     % 右端の空列だけを削る（測線番号は Excel の列順のまま）
if isempty(last)
    error('dcda:read', '%s: no diameter data.', fname);
end
D = D(:, 1:last);

med = median(D(D > P.dMin), 'omitnan');        % 0 などを除いたコア全体の中央値
bad = D <= P.dMin | D >= med + P.dMaxAboveMedian;
D(bad) = NaN;

[~, core.name] = fileparts(fname);
core.theta = raw(rows, 1);     % 回転角 [deg]（180 x 1）
core.D     = D;                % 影の幅 [mm]（180 x 測線数）。欠測・異常値は NaN
core.nBad  = sum(bad, 1);      % 測線ごとの異常値の数
core.nSec  = size(D, 2);       % 測線数
end
