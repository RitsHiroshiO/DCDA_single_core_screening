function R = S2_Sub_fit_core(core, excl, P)
%S2_SUB_FIT_CORE 1コアの全測線にロバストフィットし、美間基準の判定、重み付きスタック、コア統計量を返す
%   使う関数: S2_Sub_sine_params（振幅・位相と SE）, S2_Sub_stack（重み付きスタック）
%   d(θ) - median = c0 + a*cos(2θ) + b*sin(2θ)   （fitlm, RobustOpts = 'on'）
%   excl: 1 x 測線数 の logical（true = 除外する測線）
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

n = core.nSec;
X = [cosd(2*core.theta), sind(2*core.theta)];
v = nan(1, n);
[R.diam, R.sDiam, R.A2, R.sA2, R.phi, R.sPhi, R.R2, R.RMSE, R.nPts] = deal(v);
R.mdl    = cell(1, n);
R.status = repmat("Active", 1, n);
R.status(excl) = "Excluded";

% --- 測線ごとのロバストフィット ---
for k = find(~excl)
    y = core.D(:, k);
    if sum(~isnan(y)) < P.minPts
        R.status(k) = "NoData";
        continue
    end
    m0  = median(y, 'omitnan');                     % 桁落ちを避けるため中央値を引く
    mdl = fitlm(X, y - m0, 'RobustOpts', 'on');     % NaN の行は自動的に除かれる
    p   = S2_Sub_sine_params(mdl);
    R.diam(k) = m0 + p.c0;   R.sDiam(k) = p.sc0;    % DC オフセット C0 = 平均直径 [mm]
    R.A2(k)   = 2*p.A;       R.sA2(k)   = 2*p.sA;   % 両振幅 2A = dmax - dmin [mm]
    R.phi(k)  = p.phi;       R.sPhi(k)  = p.sPhi;   % 2θ の位相 [deg]
    R.R2(k)   = mdl.Rsquared.Adjusted;
    R.RMSE(k) = mdl.RMSE;
    R.nPts(k) = mdl.NumObservations;
    R.mdl{k}  = mdl;
end

% --- 位相の連続化と美間基準 ---
act      = R.status == "Active";
R.phiAl  = align_phase_360(R.phi);                  % 0/360 deg をまたがないよう連続化
R.phiMed = median(R.phiAl(act), 'omitnan');
R.pass   = act & R.R2 >= P.R2min & abs(R.phiAl - R.phiMed) <= P.dPhiMax;   % 美間基準（提案）
% 低振幅：要判断（暫定ルール）: R^2 は基準未満だが、RMSE がコアの中央値の P.lowAmpRMSE 倍以下（雑音は普通）
R.lowAmp = act & R.R2 < P.R2min & R.RMSE <= P.lowAmpRMSE * median(R.RMSE(act), 'omitnan');

% --- 差応力、dmax の方向、直径偏差 ---
k2s        = P.E / (1 + P.nu);                      % ひずみ -> 応力 [MPa]
R.dSig     = R.A2 ./ R.diam * k2s;                  % S_Hmax - S_hmin [MPa]
R.sdSig    = R.sA2 ./ R.diam * k2s;
R.thetaMax = mod(R.phiAl, 360) / 2;                 % dmax の方向（回転角）[deg], 0-180
R.diamDev  = R.diam - mean(R.diam(act), 'omitnan'); % Active 測線平均からの直径偏差 [mm]
R.nBad     = core.nBad;
R.crit     = [P.R2min, P.dPhiMax];                  % 表示用に美間基準の値を持たせる

% --- Active 測線の重み付きスタックとそのフィット ---
R.stack = S2_Sub_stack(core, R, act, P);              % S2_Sub_stack.m

% --- コア統計量（全 Active と最終 Pass）と1行の要約表 ---
R.stat.Active = core_stats(R, act);
R.stat.Pass   = core_stats(R, R.pass);
s = R.stack;
R.row = table(string(core.name), n, sum(act), sum(R.pass), string(strtrim(sprintf('%d ', find(excl)))), ...
    sum(core.nBad), R.stat.Active.diamMean, R.stat.Active.dSigMedian, R.stat.Pass.dSigMedian, ...
    R.stat.Active.A2CV, R.stat.Pass.A2CV, R.stat.Active.phiStd, R.stat.Pass.phiStd, R.stat.Pass.thetaMax, ...
    1e3*s.A2, 1e3*s.sA2, s.dSig, s.thetaMax, s.R2, s.pass, ...
    'VariableNames', {'Core', 'nSec', 'nActive', 'nPass', 'Excluded', 'nBadValues', 'Diam_mm', ...
    'dSigMedian_Active_MPa', 'dSigMedian_Pass_MPa', 'A2CV_Active_pct', 'A2CV_Pass_pct', ...
    'phiStd_Active_deg', 'phiStd_Pass_deg', 'thetaMax_Pass_deg', ...
    'Stack_2A_um', 'Stack_2A_SE_um', 'Stack_dSig_MPa', 'Stack_thetaMax_deg', 'Stack_R2adj', 'Stack_Pass'});
end

% ===== ローカル関数 =====
function s = core_stats(R, m)
% 測線の集合 m（logical）についてのコア統計量
s.n          = sum(m);
s.diamMean   = mean(R.diam(m));      s.diamStd = std(R.diam(m));
s.A2Mean     = mean(R.A2(m));        s.A2Std   = std(R.A2(m));   s.A2Median = median(R.A2(m));
s.A2CV       = 100 * s.A2Std / s.A2Mean;
s.dSigMedian = median(R.dSig(m));    s.dSigMean = mean(R.dSig(m));   s.dSigStd = std(R.dSig(m));
s.phiMean    = mod(mean(R.phiAl(m)), 360);   s.phiStd = std(R.phiAl(m));
s.thetaMax   = s.phiMean / 2;           s.thetaStd = s.phiStd / 2;   % α（dmax の方向）の平均と標準偏差
d = R.diam(m);  d = [d(:); NaN];     s.diamRange = max(d) - min(d);   % C0 の測線間の範囲 [mm]（max/min は NaN を無視）
s.R2Mean     = mean(R.R2(m));        s.RMSEMean = mean(R.RMSE(m));
end

function p_aligned = align_phase_360(phases)
% 位相の分布で最も大きな隙間を 0/360 の切れ目とみなし、それより小さい側に 360 を足す（美間君の方法）
p_aligned = phases;
valid = ~isnan(phases);
if sum(valid) <= 1, return; end
p  = mod(phases, 360);
ps = sort(p(valid));  ps = ps(:);
gaps = [diff(ps); ps(1) + 360 - ps(end)];
[~, iMax] = max(gaps);
if iMax < numel(gaps)
    shift = valid & (p <= ps(iMax));
    p_aligned(shift) = p_aligned(shift) + 360;
end
end
