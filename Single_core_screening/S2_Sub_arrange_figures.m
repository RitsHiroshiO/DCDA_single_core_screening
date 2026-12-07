function S2_Sub_arrange_figures(fig, slot)
% S2_SUB_ARRANGE_FIGURES  Place a figure window of Figure 3 (residual polar plots) on the screen
%
%   S2_Sub_arrange_figures(fig, slot)      % slot = 'left', 'topright' or 'bottomright'
%
%   Layout on the primary screen (any size, e.g. a laptop):
%     +---------------------------+--------------------+
%     |                           | Fig. 3a: all       |
%     | Fig. 3b: each section     | sections overlaid  |
%     | (up to about 10 sections, |                    |
%     |  so the wider space)      +--------------------+
%     |                           | [OK to proceed]    |
%     +---------------------------+--------------------+
%   The figures are placed after the PNG files are saved, so the saved files do not
%   depend on the screen. Docked figures (for example in MATLAB Online) are not moved.
%   The same method as S3_Sub_arrange_figures of Session 3 (based on
%   fit_figures_to_screen.m, DCDA course, 27 Nov 2026).
%
%      Ogasawara et al. (2026), DCDA_single_core_screening.
%      For authorship, license and citation details, see README.md and
%      CITATION.cff at https://github.com/RitsHiroshiO/DCDA_single_core_screening
%      SPDX-License-Identifier: MIT
%
%      This code was developed with substantial help from generative AI
%      (Anthropic Claude and Google Gemini).
% -------------------------------------------------------------------------

LEFT_W  = 0.58;    % width of the left column (fraction of the usable screen width)
TOP_H   = 0.80;    % height of the upper right window (fraction of the usable height)
place(fig, slot_rect(slot, LEFT_W, TOP_H));
drawnow;
end

% ========================================================================
function r = slot_rect(slot, LEFT_W, TOP_H)
% Outer position [x y w h] in pixels of one slot on the primary screen.
MARGIN_LEFT = 8;  MARGIN_RIGHT = 8;     % gaps to the screen edges
MARGIN_TOP  = 30;                        % macOS menu bar
MARGIN_BOTTOM = 50;                      % Windows taskbar / macOS Dock
oldUnits = get(groot, 'Units');
set(groot, 'Units', 'pixels');
scr = get(groot, 'ScreenSize');
mon = get(groot, 'MonitorPositions');
set(groot, 'Units', oldUnits);
if isempty(mon), mon = scr; end
i = find(mon(:,1) == 1 & mon(:,2) == 1, 1);
if isempty(i), i = 1; end
p = mon(i, :);
if any(~isfinite(p)) || p(3) < 200 || p(4) < 200, p = scr; end
A = [p(1) + MARGIN_LEFT, p(2) + MARGIN_BOTTOM, ...
     p(3) - MARGIN_LEFT - MARGIN_RIGHT, p(4) - MARGIN_BOTTOM - MARGIN_TOP];
wL = round(A(3) * LEFT_W);
hT = round(A(4) * TOP_H);
switch lower(slot)
    case 'left'
        r = [A(1), A(2), wL, A(4)];
    case 'topright'
        r = [A(1) + wL, A(2) + A(4) - hT, A(3) - wL, hT];
    case 'bottomright'
        r = [A(1) + wL, A(2), A(3) - wL, A(4) - hT];
    otherwise
        error('slot must be left, topright or bottomright.');
end
end

% ========================================================================
function place(f, r)
% Set the outer position (including the title bar) of figure f.
if isempty(f) || ~isvalid(f), return; end
try
    if strcmpi(get(f, 'WindowStyle'), 'docked'), return; end
    if isprop(f, 'WindowState') && ~strcmpi(get(f, 'WindowState'), 'normal')
        set(f, 'WindowState', 'normal');
        drawnow;
    end
    u = get(f, 'Units');
    set(f, 'Units', 'pixels');
    set(f, 'OuterPosition', r);
    set(f, 'Units', u);
catch err
    fprintf('Could not move figure: %s\n', err.message);
end
end
