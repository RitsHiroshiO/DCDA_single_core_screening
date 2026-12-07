function P = S2_params()
%S2_PARAMS Analysis parameters. To change a value, edit only this file.
%
%   Ogasawara et al. (2026), DCDA_single_core_screening.
%   For authorship, license and citation details, see README.md and
%   CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%   SPDX-License-Identifier: MIT

% Rock properties (default: Witwatersrand quartzite; Ogasawara et al., 2024)
% Change E and nu for your rock. The differential stress (dSig) scales with E/(1 + nu).
P.E  = 70e3;    % Young's modulus [MPa]
P.nu = 0.20;    % Poisson's ratio

% Mima's criteria (proposed): a section passes when both conditions hold
P.R2min   = 0.80;   % lower limit of the adjusted R^2
P.dPhiMax = 30;     % upper limit of |phi - phi_med| [deg] (phi = phase of 2-theta)

% Bad values (communication errors etc.): these readings are set to NaN
P.dMin            = 1;    % shade width <= this value [mm]
P.dMaxAboveMedian = 10;   % shade width >= median of the core + this value [mm]

P.minPts = 5;       % minimum number of valid readings for a fit

% Low-amplitude flag (provisional rule until a rescue rule is decided): when R^2 < R2min but the RMSE
% is not more than lowAmpRMSE times the median RMSE of the active sections, the section is flagged
% "LowAmp" (small amplitude, to be judged by the user). It is never excluded automatically.
P.lowAmpRMSE = 1.5;

% Horizontal axis of Figure 1: section spacing [mm]. Empty = section number;
% a value = axial distance z = (section number - 1) x spacing [mm]
P.secSpacing = [];

% Figure 3 (residual polar plots): low-weight points and 180-deg pairs (provisional rule)
P.wCut        = 0.05;  % points with robust weight below this are marked with a red x and listed
P.pairWindow  = 30;    % width of the window [deg] (mod 180 deg) for the pair check
P.pairMinPts  = 4;     % at least this number of points in the window
P.pairMinFrac = 0.5;   % and at least this fraction of the low-weight points of the section
P.lang        = 'en';  % language of Figure 3 ('en' or 'ja')

% Dialog after Figure 3 ([OK to proceed] / [Quit]) in screening mode. false = no dialog
P.pauseResidual = true;

% Name of the person who judges (empty = asked at the start)
P.operator = '';

% Window positions (fractions of the screen [left bottom width height]), so that the figures and the dialog do not overlap
P.posFig1 = [0.005 0.05 0.600 0.88];   % Figure 1 (2 x 2 diagnostics): left
P.posFig2 = [0.610 0.52 0.385 0.41];   % Figure 2 (weighted stack): upper right
P.posDlg  = [0.610 0.05 0.385 0.42];   % dialog: lower right

% File names
P.myExclFile  = 'SectionsExcluded.mat';       % excluded sections saved by the screening
P.refExclFile = 'SectionsExcludedmima2.mat';  % reference file (Mima's choice), optional
P.skipPrefix  = {'~$', 'Robust_', 'Results', 'SectionsExcluded'};  % *.xlsx files with these prefixes are not analysed
end
