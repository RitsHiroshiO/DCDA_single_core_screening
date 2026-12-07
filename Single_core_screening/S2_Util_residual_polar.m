%% S2_Util_residual_polar: 保存済みのロバスト・フィット結果から、図3（残差の極座標図）を描き直す
% For_Residual_Analysis_YYYYMMDD フォルダーの Residual_<コア名>.mat（変数 mdl, coreName）を読み、
% S2_Sub_residual_figs で図3a（全測線の重ね描き）と図3b（測線ごと）を描く。スクリーニングでも同じ関数を使う。
% 表示しなかった測線（mdl が空の測線）とその理由を note に書くと、図に表示される。
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

%% 設定
clear; close all
matFile = '';          % 空なら選択画面を出す
lang    = 'ja';        % 'ja' または 'en'
ttl     = '';          % 図の題（空なら題なし。例: コア名）
note    = '';          % 表示しなかった測線とその理由（空なら自動で番号だけ書く）
P = S2_params();

if isempty(matFile)
    [f, d] = uigetfile('Residual_*.mat', 'Select Residual_<core>.mat');
    if isequal(f, 0), return, end
    matFile = fullfile(d, f);
end
S   = load(matFile);
use = find(~cellfun(@isempty, S.mdl));
if isempty(note) && numel(use) < numel(S.mdl)
    if strcmp(lang, 'ja')
        note = sprintf('表示しなかった測線: %s', num2str(setdiff(1:numel(S.mdl), use)));
    else
        note = sprintf('Sections not shown: %s', num2str(setdiff(1:numel(S.mdl), use)));
    end
end
[figs, RS] = S2_Sub_residual_figs(S.mdl, use, P, ttl, note, lang);
exportgraphics(figs(1), sprintf('Fig3a_residual_all_%s_%s.png', S.coreName, lang), 'Resolution', 200);
exportgraphics(figs(2), sprintf('Fig3b_residual_sections_%s_%s.png', S.coreName, lang), 'Resolution', 200);
S2_Sub_arrange_figures(figs(2), 'left');      % 保存のあとで画面に並べる（図3b = 左、図3a = 右上）
S2_Sub_arrange_figures(figs(1), 'topright');
disp(RS.lowList);
for C = RS.cluster                                      % 測線ごと（v5）
    fprintf('Sec %d: low-weight points %d; at %s and %s deg: %d (found = %d)\n', C.sec, C.nAll, ...
        C.range1, C.range2, C.n, C.found);
end
