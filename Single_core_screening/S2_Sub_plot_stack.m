function fig = S2_Sub_plot_stack(core, R, P, ttl)
%S2_SUB_PLOT_STACK 図2: Active 測線の重み付きスタック（黒点）とそのフィット（黒の太線）を、
%   測線ごとのフィット曲線（色線、太線 = Pass）と重ねて描く（数値は操作ダイアログと Markdown ログに出す）
%   文字サイズ: 軸 14 pt、図題 16 pt。図の位置と大きさは P.posFig2（画面に対する比率）
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

fig = figure(2);  clf(fig);                               % 図2
set(fig, 'Units', 'normalized', 'Position', P.posFig2, 'Color', 'w');
th  = core.theta;  c = lines(core.nSec);  t = R.stack;
act = find(R.status == "Active");

ax = axes(fig);  hold(ax, 'on');  grid(ax, 'on');  box(ax, 'on');
ax.FontSize = 14;  ax.LineWidth = 1;
h = gobjects(0);
for k = act
    h(1) = plot(ax, th, 1e6*R.A2(k)/2*cosd(2*th - R.phi(k))/R.diam(k), '-', 'Color', c(k, :), ...
        'LineWidth', 0.8 + 1.7*R.pass(k));
end
h(2) = plot(ax, th, 1e6*t.strain, 'k.', 'MarkerSize', 12);
h(3) = plot(ax, th, 1e6*t.fit, 'k-', 'LineWidth', 3);
ym = max([200, ceil(max(abs(1e6*t.strain), [], 'omitnan')/100)*100]);
xlim(ax, [0 360]);  xticks(ax, 0:60:360);  ylim(ax, [-ym ym]);
xlabel(ax, 'Rotation angle (deg)');  ylabel(ax, 'Strain (\mu\epsilon)');
title(ax, ttl, 'Interpreter', 'none', 'FontSize', 16);
names = {'Fit per section (thick = Pass)', 'Weighted stack', 'Fit to stack'};
k0 = 1 + isempty(act);
legend(ax, h(k0:3), names(k0:3), 'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 12);
end
