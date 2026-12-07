function s = S2_Sub_stack(core, R, act, P)
%S2_SUB_STACK 測線の集合 act（logical）のひずみ (d - C0)/C0 を、各測線のロバストフィットの重みで角度ごとに重み付き平均し、
% そのスタックにロバストフィットする。2A と C0 は Active 測線の平均直径で mm に換算する
%   R には S2_Sub_fit_core の結果（mdl, diam, phiMed）を渡す。シミュレーション（DCDA_stack_simulation）でも使う
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

nt  = numel(core.theta);
X   = [cosd(2*core.theta), sind(2*core.theta)];
k2s = P.E / (1 + P.nu);                             % ひずみ -> 応力 [MPa]
num = zeros(nt, 1);  den = zeros(nt, 1);
for k = find(act)
    w  = robust_weights(R.mdl{k}, nt);
    e  = (core.D(:, k) - R.diam(k)) / R.diam(k);
    ok = ~isnan(e) & w > 0;
    num(ok) = num(ok) + w(ok).*e(ok);
    den(ok) = den(ok) + w(ok);
end
s.nSec = sum(act);
s.strain = num ./ den;   s.strain(den == 0) = NaN;   % スタック値（ひずみ）
s.weightSum = den;
[s.A2, s.sA2, s.C0, s.sC0, s.phi, s.sPhi, s.dPhi, s.thetaMax, s.R2, s.RMSE, s.dSig, s.sdSig] = deal(NaN);
s.fit = nan(nt, 1);  s.pass = false;  s.mdl = [];
if sum(~isnan(s.strain)) < P.minPts, return, end

mdl = fitlm(X, s.strain, 'RobustOpts', 'on');
p   = S2_Sub_sine_params(mdl);
Dm  = mean(R.diam(act));
s.A2   = 2*p.A*Dm;          s.sA2 = 2*p.sA*Dm;      % [mm]
s.C0   = Dm*(1 + p.c0);     s.sC0 = Dm*p.sc0;       % [mm]
s.phi  = p.phi;             s.sPhi = p.sPhi;        % [deg]
s.dPhi = mod(p.phi - R.phiMed + 180, 360) - 180;    % phi_med からのずれ [deg]
s.thetaMax = p.phi / 2;
s.R2   = mdl.Rsquared.Adjusted;
s.RMSE = mdl.RMSE;                                  % [ひずみ]
s.dSig = 2*p.A*k2s;         s.sdSig = 2*p.sA*k2s;   % [MPa]
s.pass = s.R2 >= P.R2min && abs(s.dPhi) <= P.dPhiMax;
s.fit  = predict(mdl, X);
s.mdl  = mdl;
end

function w = robust_weights(mdl, n)
% ロバストフィットの重みを、元データの行（n 行）にそろえて返す（使われなかった行は 0）
w   = zeros(n, 1);
rw  = mdl.Robust.Weights;
sub = mdl.ObservationInfo.Subset;
if numel(rw) == n
    w = rw;  w(~sub) = 0;
else
    w(sub) = rw;
end
w(isnan(w)) = 0;
end
