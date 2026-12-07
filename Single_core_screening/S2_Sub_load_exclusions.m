function EX = S2_Sub_load_exclusions(file, names)
%S2_SUB_LOAD_EXCLUSIONS 除外測線ファイル(.mat)を読み、names（コア名の string 配列）の順に除外測線番号を返す
%   EX{b} = コア names(b) で除外する測線番号の行ベクトル
%   対応する形式:
%     (1) この版が保存する table（変数 CoreName, Excluded）
%     (2) 美間君の旧形式の cell 配列 {No, コア名, 除外数, 除外1, 除外2, ...}（0 は空き）
%   コア名で照合する。旧形式で2列目がコア名でない場合だけ、行の順番で対応させる。
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

S = load(file);
f = fieldnames(S);
V = S.(f{1});
if istable(V)
    refNames = string(V.CoreName);
    refEx    = V.Excluded;
else
    refNames = strings(size(V, 1), 1);
    if all(cellfun(@(x) ischar(x) || isstring(x), V(:, 2)))
        refNames = string(V(:, 2));
    end
    refEx = cell(size(V, 1), 1);
    for i = 1:size(V, 1)
        c = V(i, 4:end);
        c = [c{cellfun(@(x) isnumeric(x) && isscalar(x), c)}];
        refEx{i} = c(c > 0);
    end
end
refNames = erase(refNames, '.xlsx');
byOrder  = all(refNames == "");
if byOrder
    warning('dcda:excl', '%s has no core names: matched by row order.', file);
end

EX = cell(numel(names), 1);
for b = 1:numel(names)
    i = find(strcmpi(refNames, names(b)), 1);
    if isempty(i) && byOrder && b <= numel(refEx)
        i = b;
    end
    if isempty(i)
        warning('dcda:excl', '%s: not found in %s. No section is excluded.', names(b), file);
        EX{b} = [];
    else
        EX{b} = reshape(refEx{i}, 1, []);
    end
end
end
