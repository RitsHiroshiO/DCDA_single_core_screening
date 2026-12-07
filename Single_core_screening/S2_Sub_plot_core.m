function fig = S2_Sub_plot_core(core, R, P, ttl)
%S2_SUB_PLOT_CORE 1コアの診断図（2 x 2）を描く
%   (1) 生データ  (2) ひずみと測線ごとのフィット曲線
%   (3) 両振幅 2A と DC オフセット C0 の差 ± SE（yyaxis）  (4) 位相のずれ ± SE と R^2（yyaxis）
%   塗りつぶし・太線 = Pass、白抜き・細線 = 不合格、灰色 = 除外
%   文字サイズ: 軸 14 pt、パネル題 15 pt、図題 18 pt。図の位置と大きさは P.posFig1（画面に対する比率）
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

fs  = 14;                                                 % 軸の文字サイズ [pt]
fig = figure(1);  clf(fig);                               % 図1
set(fig, 'Units', 'normalized', 'Position', P.posFig1, 'Color', 'w');
tl  = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, ['Fig. 1 (≈ Graph A of Funato & Ito): ' ttl], 'Interpreter', 'none', 'FontWeight', 'bold', 'FontSize', 18);
n   = core.nSec;  c = lines(n);  th = core.theta;
act = find(R.status == "Active");
% 下段の横軸: 測線番号、または P.secSpacing [mm] を与えた場合は軸方向距離 z
if isempty(P.secSpacing)
    xs = 1:n;  xl = [0.5 n + 0.5];  xt = 1:n;  xlab = 'Core section';
else
    xs = (0:n-1)*P.secSpacing;  xl = [-0.5 n - 0.5]*P.secSpacing;  xt = xs;  xlab = 'Axial distance z (mm)';
end
mfc = @(k) R.pass(k)*c(k, :) + ~R.pass(k)*[1 1 1];        % マーカーの塗り色
ms  = 8;  lw = 1.5;

% (1) 生データ
ax = new_axes(tl, fs);
for k = 1:n
    if ismember(k, act)
        plot(ax, th, core.D(:, k), '.', 'Color', c(k, :), 'MarkerSize', 7);
    else
        plot(ax, th, core.D(:, k), '.', 'Color', [0.75 0.75 0.75], 'MarkerSize', 5);
    end
end
med  = median(core.D(:), 'omitnan');
nOut = sum(abs(core.D(:) - med) > 0.05);
xlim(ax, [0 360]);  xticks(ax, 0:60:360);  ylim(ax, med + [-0.05 0.05]);
xlabel(ax, 'Rotation angle (deg)');  ylabel(ax, 'Shade width (mm)');
title(ax, {'Raw data (grey = excluded)', sprintf('%d bad values set to NaN; %d points off scale', ...
    sum(core.nBad), nOut)}, 'FontWeight', 'normal');

% (2) ひずみと測線ごとのロバストフィット曲線（重み付きスタックは図2: S2_Sub_plot_stack）
ax = new_axes(tl, fs);
for k = act
    plot(ax, th, 1e6*(core.D(:, k) - R.diam(k))/R.diam(k), '.', 'Color', c(k, :), 'MarkerSize', 5);
    plot(ax, th, 1e6*R.A2(k)/2*cosd(2*th - R.phi(k))/R.diam(k), '-', 'Color', c(k, :), ...
        'LineWidth', 0.8 + 1.7*R.pass(k));
end
xlim(ax, [0 360]);  xticks(ax, 0:60:360);  ylim(ax, strain_ylim(core, R, act));
xlabel(ax, 'Rotation angle (deg)');  ylabel(ax, 'Strain (\mu\epsilon)');
title(ax, 'Robust sinusoidal fit per section (thick line = Pass)', 'FontWeight', 'normal');

% (3) 両振幅 2A ± SE（左軸）と DC オフセット C0 の測線間の差 ± SE（右軸）。単位はともに um
%     左右の目盛り間隔を同じにし、2A を上側、C0 の差を下側に、近づけて重ならないように置く
ax  = new_axes(tl, fs);
cL  = [0 0.45 0.74];  cR = [0.47 0.67 0.19];             % 左軸・右軸の色
a2  = 1e3*R.A2;   sa2 = 1e3*R.sA2;                        % [um]
dv  = 1e3*R.diamDev;  sdv = 1e3*R.sDiam;                  % [um]
[limL, limR, s] = paired_limits(a2(act), dv(act));
yyaxis(ax, 'left');
plot(ax, xs(act), a2(act), '-.', 'Color', cL, 'LineWidth', lw);
for k = act
    errorbar(ax, xs(k), a2(k), sa2(k), 'o', 'Color', c(k, :), 'MarkerFaceColor', mfc(k), 'MarkerSize', ms, 'LineWidth', lw);
end
ylim(ax, limL);  yticks(ax, limL(1):s:limL(2));  ax.YColor = cL;
ylabel(ax, '2A = d_{max} - d_{min} (\mum)');
yyaxis(ax, 'right');
plot(ax, xs(act), dv(act), '-.', 'Color', cR, 'LineWidth', lw);
for k = act
    errorbar(ax, xs(k), dv(k), sdv(k), 's', 'Color', c(k, :), 'MarkerFaceColor', mfc(k), 'MarkerSize', ms, 'LineWidth', lw);
end
yline(ax, 0, ':', 'Color', cR, 'LineWidth', 1);
ylim(ax, limR);  yticks(ax, limR(1):s:limR(2));  ax.YColor = cR;
ylabel(ax, 'C_0 - mean (\mum)');
xlim(ax, xl);  xticks(ax, xt);  xlabel(ax, xlab);
title(ax, sprintf('2A (circles, left) and C_0 (squares, right) \\pm SE; tick %g \\mum', s), 'FontWeight', 'normal');

% (4) 位相のずれ ± SE（左軸）と R^2（右軸）。左右とも 6 区間で目盛りをそろえる
ax  = new_axes(tl, fs);
cL  = [0.85 0.33 0.10];  cR = [0.49 0.18 0.56];
dph = R.phiAl - R.phiMed;
yyaxis(ax, 'left');
plot(ax, xs(act), dph(act), '-.', 'Color', cL, 'LineWidth', lw);
for k = act
    errorbar(ax, xs(k), dph(k), R.sPhi(k), 'o', 'Color', c(k, :), 'MarkerFaceColor', mfc(k), 'MarkerSize', ms, 'LineWidth', lw);
end
yline(ax, [-1 1]*P.dPhiMax, ':', 'Color', cL, 'LineWidth', 2);
ylim(ax, [-180 180]);  yticks(ax, -180:60:180);  ax.YColor = cL;
ylabel(ax, '\phi - \phi_{med} (deg)');
yyaxis(ax, 'right');
plot(ax, xs(act), R.R2(act), '-.', 'Color', cR, 'LineWidth', lw);
for k = act
    plot(ax, xs(k), R.R2(k), 's', 'Color', c(k, :), 'MarkerFaceColor', mfc(k), 'MarkerSize', ms, 'LineWidth', lw);
end
yline(ax, P.R2min, ':', 'Color', cR, 'LineWidth', 2);
ylim(ax, [-0.2 1]);  yticks(ax, -0.2:0.2:1);  ax.YColor = cR;
ylabel(ax, 'Adjusted R^2');
xlim(ax, xl);  xticks(ax, xt);  xlabel(ax, xlab);
title(ax, sprintf('Phase (circles), R^2 (squares); dotted: Mima''s criteria (proposed); \\phi_{med} = %.1f^o', R.phiMed), ...
    'FontWeight', 'normal');
end

% ===== ローカル関数 =====
function ax = new_axes(tl, fs)
ax = nexttile(tl);  hold(ax, 'on');  grid(ax, 'on');  box(ax, 'on');
ax.FontSize = fs;  ax.TitleFontSizeMultiplier = 15/14;  ax.LineWidth = 1;
end

function yl = strain_ylim(core, R, act)
% Active 測線のひずみの 99 パーセンタイルから、ひずみ軸の表示範囲 [um/m] を決める
yl = [-700 700];
if isempty(act), return, end
E  = 1e6*(core.D(:, act) - R.diam(act))./R.diam(act);
ym = max(200, ceil(prctile(abs(E(:)), 99)/100)*100);
yl = [-ym ym];
end

function [limL, limR, s] = paired_limits(top, bot)
% 左軸（上側に置く値 top）と右軸（下側に置く値 bot）の表示範囲を、同じ高さ H・同じ目盛り間隔 s で決める。
% 範囲は SE を含めず値だけで決め（SE バーは枠外に出ることがある）、2系列の間隔を目盛り約1つ分にする
top = top(~isnan(top));  bot = bot(~isnan(bot));
if isempty(top) || isempty(bot), limL = [0 1]; limR = [0 1]; s = 0.25; return, end
wT = max(max(top) - min(top), 0.5);  wB = max(max(bot) - min(bot), 0.5);   % 1系列だけでも幅 0.5 um を確保
s  = nice_step((wT + wB)/8);
topL = ceil(max(top)/s + 0.25)*s;                        % 上端に 1/4 目盛り以上の余白
botR = floor(min(bot)/s - 0.25)*s;                       % 下端に 1/4 目盛り以上の余白
H = s*ceil((wT + wB)/s);
while true                                               % 2A の最小値が C0 の最大値より上に来るまで H を広げる
    limL = topL - [H 0];  limR = botR + [0 H];
    if (min(top) - limL(1))/H > (max(bot) - limR(1))/H + 0.06, break, end
    H = H + s;
end
end

function s = nice_step(x)
% x 以上で最小の 1, 2, 5 x 10^n
if ~(x > 0), s = 1; return, end
e = 10^floor(log10(x));
m = [1 2 5 10];
s = e*m(find(m >= x/e - 1e-9, 1));
end
