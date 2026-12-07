function [L, rowSec] = S2_Sub_section_table(R, style)
%S2_SUB_SECTION_TABLE 1コアの結果を文字列の cell 配列 L で返す（操作ダイアログ・コマンドウィンドウ・Markdown ログで共通）
%   style = 'txt'（桁揃え）または 'md'（Markdown の表）
%   順番: Stack / （空行）Active, Pass, phi_med / （空行）美間基準の説明 / （空行）測線ごとの結果
%   rowSec(i) = L{i} が測線 k の行なら k、それ以外は 0（ダイアログで測線を選ぶのに使う）
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

hdr = {'Sec', 'Status', 'Pass', 'N (bad)', 'Dia. dev. [um]', '2A [um]', 'dSig [MPa]', ...
       'dPhi [deg]', 'thetaMax [deg]', 'Adj. R2', 'RMSE [um]'};
pm  = @(x, e, f) sprintf([f ' ± ' strrep(f, '+', '')], x, e);   % SE・標準偏差には符号を付けない
yn  = {'-', 'Yes'};  pf = {'Fail', 'Pass'};
n   = numel(R.status);
act = R.status == "Active";

% Stack の行（± は SE）
t  = R.stack;  Dm = mean(R.diam(act));
rS = {'Stack', sprintf('n = %d', t.nSec), pf{t.pass + 1}, sprintf('%d', sum(~isnan(t.strain))), ...
      pm(1e3*(t.C0 - Dm), 1e3*t.sC0, '%+.1f'), pm(1e3*t.A2, 1e3*t.sA2, '%.2f'), pm(t.dSig, t.sdSig, '%.1f'), ...
      pm(t.dPhi, t.sPhi, '%+.1f'), sprintf('%.1f', t.thetaMax), sprintf('%.3f', t.R2), sprintf('%.2f', 1e3*t.RMSE*Dm)};

% Active と Pass の行（± は測線間の標準偏差）
G = [group_row(R, 'Active', act, pm); group_row(R, 'Pass', R.pass, pm)];

% 測線ごとの行（± は SE）
C = repmat({'-'}, n, numel(hdr));
for k = 1:n
    C(k, 1:4) = {sprintf('%d', k), char(R.status(k)), yn{R.pass(k) + 1}, sprintf('- (%d)', R.nBad(k))};
    if R.lowAmp(k), C{k, 3} = 'LowAmp'; end                          % 低振幅：要判断（暫定）
    if ~act(k), continue, end
    C(k, 4:end) = { sprintf('%d (%d)', R.nPts(k), R.nBad(k)), pm(1e3*R.diamDev(k), 1e3*R.sDiam(k), '%+.1f'), ...
        pm(1e3*R.A2(k), 1e3*R.sA2(k), '%.2f'), pm(R.dSig(k), R.sdSig(k), '%.1f'), ...
        pm(R.phiAl(k) - R.phiMed, R.sPhi(k), '%+.1f'), sprintf('%.1f', R.thetaMax(k)), ...
        sprintf('%.3f', R.R2(k)), sprintf('%.2f', 1e3*R.RMSE(k)) };
end

txtPhi  = sprintf('phi_med = %.1f deg (thetaMax = %.1f deg)', R.phiMed, mod(R.phiMed, 360)/2);
a = R.stat.Active;  p = R.stat.Pass;
txtFI   = sprintf(['Funato-Ito method (mean ± SD of per-section delta d = 2A and alpha = thetaMax): ' ...
    'Pass (n = %d) %.2f ± %.2f um, %.1f ± %.1f deg; Active (n = %d) %.2f ± %.2f um, %.1f ± %.1f deg'], ...
    p.n, 1e3*p.A2Mean, 1e3*p.A2Std, p.thetaMax, p.thetaStd, a.n, 1e3*a.A2Mean, 1e3*a.A2Std, a.thetaMax, a.thetaStd);
txtC0   = sprintf('C0 between active sections: SD %.1f um, range %.1f um (recorded; cause not interpreted)', ...
    1e3*a.diamStd, 1e3*a.diamRange);
txtCrit = sprintf(['Mima''s criteria (proposed): Pass = Adj. R2 >= %.2f and |dPhi| <= %g deg ' ...
    '(dPhi = phi - phi_med; phi = phase of 2-theta, i.e. +-%g deg in the direction of dmax)'], R.crit, R.crit(2)/2);
txtLow  = ['LowAmp = Adj. R2 below the criterion but RMSE not larger than usual: small amplitude, to be judged by ' ...
    'the user (provisional; never excluded automatically). Sections are excluded only by the user.'];
txtNote = '±: SE for Stack and each section; standard deviation between sections for Active and Pass';

if strcmp(style, 'md')
    row = @(r) ['| ' strjoin(r, ' | ') ' |'];
    sep = ['|' repmat(' :---: |', 1, numel(hdr))];
    L = [{row(hdr); sep; row(rS); row(G(1, :)); row(G(2, :)); ''; ['- ' txtPhi]; ['- ' txtFI]; ['- ' txtC0]; ''; ...
          ['- ' txtCrit]; ['- ' txtLow]; ['- ' txtNote]; ''; row(hdr); sep}; cellfun(row, num2cell(C, 2), 'UniformOutput', false)];
    rowSec = zeros(numel(L), 1);
else
    w   = max(cellfun(@numel, [hdr; rS; G; C]), [], 1);
    fmt = @(r) strjoin(arrayfun(@(i) pad(r{i}, w(i), 'left'), 1:numel(w), 'UniformOutput', false), '  ');
    L = [{fmt(hdr); fmt(rS); ''; fmt(G(1, :)); fmt(G(2, :)); txtPhi; txtFI; txtC0; ''; txtCrit; txtLow; txtNote; ''; fmt(hdr)}; ...
         cellfun(fmt, num2cell(C, 2), 'UniformOutput', false)];
    rowSec = [zeros(numel(L) - n, 1); (1:n)'];
end
end

function r = group_row(R, name, m, pm)
% 測線の集合 m（logical）の平均 ± 標準偏差の行
dP = R.phiAl(m) - R.phiMed;
r  = {name, sprintf('n = %d', sum(m)), '-', '-', pm(1e3*mean(R.diamDev(m)), 1e3*std(R.diamDev(m)), '%+.1f'), ...
      pm(1e3*mean(R.A2(m)), 1e3*std(R.A2(m)), '%.2f'), pm(mean(R.dSig(m)), std(R.dSig(m)), '%.1f'), ...
      pm(mean(dP), std(dP), '%+.1f'), sprintf('%.1f', mod(mean(R.phiAl(m)), 360)/2), ...
      sprintf('%.3f', mean(R.R2(m))), sprintf('%.2f', 1e3*mean(R.RMSE(m)))};
end
