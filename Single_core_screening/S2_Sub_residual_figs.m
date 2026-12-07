function [figs, RS] = S2_Sub_residual_figs(mdl, use, P, ttl, note, lang)
%S2_SUB_RESIDUAL_FIGS 図3: ロバスト・フィットの残差（重みなし）の極座標図を2枚描き、判定材料をまとめる
%   mdl  : 1 x 測線数 の cell（各測線の fitlm の結果。使わない測線は空でよい）
%   use  : 図に描く測線の番号
%   ttl  : 図の題（コア名など。空でもよい）
%   note : 表示しなかった測線とその理由（例: 'Sections 1, 10, 11 not shown: trial exclusion by H. Ogasawara'）
%   lang : 'en' または 'ja'
%   図3a = 全測線の重ね描き、図3b = 測線ごと（最後のパネルがスタック）
%   半径 R0 の点線の円が残差 0。外側 = 影の幅が大きい側。赤い x = ロバスト重み < P.wCut の点
%   RS: 残差・重み・重みの小さい点のロール角一覧と、ロール角で約180°離れた2か所への集中の判定
%       （RS.cluster は測線ごとの構造体配列。2026-11-09 v5：コア全体ではなく測線ごとに判定する）
%   回転角は「0°の行から2°おき」とする（説明変数 cos2θ, sin2θ からは θ と θ+180° を区別できないため）
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

if nargin < 6 || isempty(lang), lang = 'en'; end
nSec = numel(mdl);  use = use(:)';
nt   = height(mdl{use(1)}.Residuals);
th   = (0:nt-1)' * 2;
Res  = nan(nt, nSec);  W = nan(nt, nSec);
for k = use
    Res(:, k) = 1e3 * mdl{k}.Residuals.Raw;          % y - 予測値 [um]
    w = mdl{k}.Robust.Weights;
    if numel(w) == nt, W(:, k) = w; else, W(mdl{k}.ObservationInfo.Subset, k) = w; end
end
stackRes = mean(Res(:, use), 2, 'omitnan');
R0  = 1.2 * max(abs(Res(:)), [], 'omitnan');
rr  = @(x) max(R0 + x, 0);
rmsSec = sqrt(mean(Res.^2, 1, 'omitnan'));
low    = W < P.wCut;                                  % 重みがほぼ 0 の点
nLow   = sum(low, 1);

% 重みの小さい点のロール角一覧と、180°離れた2か所への集中（mod 180° で幅 P.pairWindow の窓に集まるか）
[ii, kk] = find(low);
RS.lowList = table(kk, th(ii), Res(sub2ind(size(Res), ii, kk)), ...
    'VariableNames', {'Section', 'RollAngle_deg', 'Residual_um'});
% 測線ごとに判定する（別々の測線の別々の特徴が、まとめて数えると互いを薄めてしまうため）
cl = cell(1, numel(use));
for i = 1:numel(use)
    cl{i} = pair_cluster(th(low(:, use(i))), P);  cl{i}.sec = use(i);
end
RS.cluster = [cl{:}];                                  % 1 x 描いた測線数
RS.th = th;  RS.Res = Res;  RS.W = W;  RS.stackRes = stackRes;  RS.R0 = R0;
RS.rmsSec = rmsSec;  RS.nLow = nLow;  RS.use = use;

% 文字（英語・日本語）
if strcmp(lang, 'ja')
    s.t1 = 'ロバスト・フィットの残差（重みなし、単位 µm）';
    s.t2 = {sprintf('点線の円 = 残差 0（半径 %.0f µm）、外側 = 影の幅が大きい側、', R0), ...
            sprintf('色 = 測線、赤い × = 重み %.2f 未満、黒 = スタック', P.wCut)};
    s.sec = '測線 %d：RMS %.1f µm、重み<%.2f %d点';  s.stk = 'スタック：RMS %.1f µm';
else
    s.t1 = 'Robust-fit residuals (unweighted, µm)';
    s.t2 = {sprintf('Dotted circle = zero residual (radius %.0f µm); outside = wider shade;', R0), ...
            sprintf('colour = section; red × = weight < %.2f; black = stack', P.wCut)};
    s.sec = 'Sec %d: RMS %.1f µm, %d pts w<%.2f';  s.stk = 'Stack: RMS %.1f µm';
end
head = s.t1;  if ~isempty(ttl), head = [ttl, ' ', s.t1]; end    % core name and title in one line
foot = s.t2;                                           % the explanation in two lines
if ~isempty(note), foot = [foot, {note}]; end
for C = RS.cluster([RS.cluster.found])                % 図では短く（全文はログ）。v5.1：長すぎて左右が切れたため
    if strcmp(lang, 'ja')
        foot{end+1} = sprintf('測線 %d：低重み %d/%d 点が %s° と %s° に集中 → コア写真を確認（局所的な特徴の可能性）', ...
            C.sec, C.n, C.nAll, C.range1, C.range2);
    else
        foot{end+1} = sprintf('Sec %d: %d/%d low-weight pts at %s° and %s° (same diameter) – check core photo (possible local feature)', ...
            C.sec, C.n, C.nAll, C.range1, C.range2);
    end
end
c = lines(nSec);  t = deg2rad([th; th(1)]);  circ = deg2rad(0:360);

% 図3a: 重ね描き
figs(1) = figure('Units', 'inches', 'Position', [1 1 9 9.4], 'Color', 'w');
tl = tiledlayout(figs(1), 1, 1, 'Padding', 'compact');
title(tl, head, 'Interpreter', 'none', 'FontSize', 15);
subtitle(tl, foot, 'Interpreter', 'none', 'FontSize', 11);
pax = polaraxes(tl);  hold(pax, 'on');
polarplot(pax, circ, R0*ones(size(circ)), 'k:', 'LineWidth', 1);
for k = use
    polarplot(pax, deg2rad(th), rr(Res(:, k)), '.', 'Color', c(k, :), 'MarkerSize', 8);
    polarplot(pax, deg2rad(th(low(:, k))), rr(Res(low(:, k), k)), 'rx', 'MarkerSize', 8, 'LineWidth', 1.2);
end
polarplot(pax, t, rr([stackRes; stackRes(1)]), 'k-', 'LineWidth', 2.5);
pax.FontSize = 14;  pax.ThetaTick = 0:30:330;  rlim(pax, [0 2*R0]);
pax.RTick = R0 + (-R0:R0/2:R0);  pax.RTickLabel = compose('%+.0f', -R0:R0/2:R0);

% 図3b: 測線ごと
nP = numel(use) + 1;  nc = ceil(sqrt(nP));  nr = ceil(nP/nc);
figs(2) = figure('Units', 'inches', 'Position', [0.5 0.5 14 3.2*nr + 1], 'Color', 'w');
tl = tiledlayout(figs(2), nr, nc, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, head, 'Interpreter', 'none', 'FontSize', 15);
subtitle(tl, foot, 'Interpreter', 'none', 'FontSize', 11);
for i = 1:nP
    pax = polaraxes(tl);  pax.Layout.Tile = i;  hold(pax, 'on');
    polarplot(pax, circ, R0*ones(size(circ)), 'k:');
    if i < nP
        k = use(i);
        polarplot(pax, deg2rad(th), rr(Res(:, k)), '.', 'Color', c(k, :), 'MarkerSize', 6);
        polarplot(pax, deg2rad(th(low(:, k))), rr(Res(low(:, k), k)), 'rx', 'MarkerSize', 7);
        if strcmp(lang, 'ja'), tx = sprintf(s.sec, k, rmsSec(k), P.wCut, nLow(k));
        else, tx = sprintf(s.sec, k, rmsSec(k), nLow(k), P.wCut); end
        C = RS.cluster([RS.cluster.sec] == k);
        if C.found                                      % 180°対の集中があれば2行目に位置を書く
            if strcmp(lang, 'ja'), tx = {tx, sprintf('180°対：%s° と %s°（%d/%d点）', C.range1, C.range2, C.n, C.nAll)};
            else, tx = {tx, sprintf('Pair: %s° and %s° (%d/%d pts)', C.range1, C.range2, C.n, C.nAll)}; end
        end
    else
        polarplot(pax, t, rr([stackRes; stackRes(1)]), 'k-', 'LineWidth', 2);
        tx = sprintf(s.stk, sqrt(mean(stackRes.^2, 'omitnan')));
    end
    title(pax, tx, 'FontWeight', 'normal', 'FontSize', 11);
    rlim(pax, [0 2*R0]);  pax.RTickLabel = {};  pax.ThetaTick = 0:90:270;  pax.FontSize = 10;
end
end

function C = pair_cluster(a, P)
% 重みの小さい点のロール角 a [deg] を mod 180° にとり、幅 P.pairWindow の窓に集まる最大の点数を探す。
% 窓内の点が P.pairMinPts 点以上かつ全体の P.pairMinFrac 以上で、θ < 180° と θ >= 180° の両方を含めば、
% 「ロール角で約180°離れた2か所に集中」と判定する（影の幅は両側の縁の距離なので、表面の一点の凸部は
% 180°離れた2か所に現れる）。判定は表示だけで、測線を除外しない（暫定ルール）。
% 1本の測線の点だけを渡す。range1・range2 は窓に入った点のロール角の範囲（例 '64–94' と '244–274'）で、
% コア写真のどこを見ればよいかを示す。
C = struct('found', false, 'center', NaN, 'n', 0, 'nAll', numel(a), 'frac', NaN, ...
    'halfWidth', P.pairWindow/2, 'range1', '', 'range2', '', 'sec', NaN);
if numel(a) < P.pairMinPts, return, end
a = a(:);  m = mod(a, 180);  best = 0;
for c0 = 0:1:179
    in = abs(mod(m - c0 + 90, 180) - 90) <= P.pairWindow/2;
    if sum(in) > best, best = sum(in); cbest = c0; inBest = in; end
end
d  = mod(m(inBest) - cbest + 90, 180) - 90;            % 窓の中心からのずれ（-15〜+15°）
lo = mod(cbest + min(d), 180);  hi = lo + (max(d) - min(d));
C.center = round(mod(cbest + mean(d), 180));  C.n = best;  C.frac = best/numel(a);
C.range1 = sprintf('%d–%d', round(lo), round(mod(hi, 360)));
C.range2 = sprintf('%d–%d', round(lo + 180), round(mod(hi + 180, 360)));
C.found = best >= P.pairMinPts && C.frac >= P.pairMinFrac && any(a(inBest) < 180) && any(a(inBest) >= 180);
end
