function p = S2_Sub_sine_params(mdl)
%S2_SUB_SINE_PARAMS fitlm の係数 [c0 a b] から、c0, 片振幅 A, 位相 phi と、それぞれの SE（共分散を含む誤差伝播）を求める
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

c  = mdl.Coefficients.Estimate;
V  = mdl.CoefficientCovariance(2:3, 2:3);
p.c0  = c(1);   p.sc0 = mdl.Coefficients.SE(1);
p.A   = hypot(c(2), c(3));
gA    = [c(2), c(3)] / p.A;                         % dA/d[a b]
gP    = [-c(3), c(2)] / p.A^2 * 180/pi;             % dphi/d[a b]  [deg]
p.sA  = sqrt(gA*V*gA');
p.phi = mod(atan2d(c(3), c(2)), 360);
p.sPhi = sqrt(gP*V*gP');
end
