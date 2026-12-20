%% Step 1, Part A: Built-in (polarization) charge at the AlGaN/GaN interface
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Formulas: K. Liu and X. Li, "Polarization properties of wurtzite III nitride
% indicate the principle of polarization engineering", arXiv:1808.07211 (2018).
%   Eq. (1)      spontaneous polarization of AlxGa1-xN (hexagonal reference)
%   Eq. (4)-(5)  piezoelectric constants e33 and e31 of AlxGa1-xN
%   Eq. (11)     effective piezoelectric coefficient e_eff
%   Eq. (12)     polarization difference dP at the junction
% Lattice and elastic constants of GaN and AlN: I. Vurgaftman and J. R. Meyer,
% J. Appl. Phys. 94, 3675 (2003). Alloy values use linear interpolation.

clear; clc; close all;

%% 1. Constants
q = 1.602176634e-19;            % charge of one electron (C)

a_GaN   = 3.189;  a_AlN   = 3.112;   % lattice constant a (Angstrom)
C13_GaN = 106;    C13_AlN = 108;     % elastic constant C13 (GPa)
C33_GaN = 398;    C33_AlN = 373;     % elastic constant C33 (GPa)

%% 2. Formulas from Liu and Li (x = fraction of aluminium, 0 to 1)
Psp = @(x)  0.0072*x.^2 - 0.0127*x + 1.3389;    % Eq. (1), C/m^2
e33 = @(x)  0.3949*x.^2 + 0.6324*x + 0.6149;    % Eq. (4), C/m^2
e31 = @(x) -0.0573*x.^2 - 0.2536*x - 0.3582;    % Eq. (5), C/m^2

a   = @(x) x*a_AlN   + (1-x)*a_GaN;             % lattice constant of AlGaN
C13 = @(x) x*C13_AlN + (1-x)*C13_GaN;           % elastic constants of AlGaN
C33 = @(x) x*C33_AlN + (1-x)*C33_GaN;

e_eff = @(x) 2*(e31(x) - Psp(x) - (C13(x)./C33(x)).*e33(x));   % Eq. (11)

%% 3. Self-check against the paper (it reports -3.72 for GaN and -4.97 for AlN)
fprintf('Self-check: e_eff(GaN) = %.2f C/m^2 (paper: -3.72)\n', e_eff(0));
fprintf('Self-check: e_eff(AlN) = %.2f C/m^2 (paper: -4.97)\n\n', e_eff(1));

%% 4. AlGaN grown on GaN, for aluminium from 5% to 40%
x    = linspace(0.05, 0.40, 36);
eps1 = (a_GaN - a(x)) ./ a(x);              % stretch (strain) of the AlGaN layer
dP   = (Psp(x) - Psp(0)) + e_eff(x).*eps1;  % Eq. (12), C/m^2

% A negative dP leaves a positive charge at the junction, which pulls in electrons.
n_max = -dP / q / 1e4;                      % built-in charge, in charges per cm^2

%% 5. Prof. Li's device in Paper 1: AlGaN layer with 20% aluminium
x0   = 0.20;
eps0 = (a_GaN - a(x0)) / a(x0);
dP0  = (Psp(x0) - Psp(0)) + e_eff(x0)*eps0;
n0   = -dP0 / q / 1e4;

fprintf('Prof. Li''s device (Paper 1): x = %.2f\n', x0);
fprintf('  Strain of AlGaN layer   = %.5f\n', eps0);
fprintf('  Polarization difference = %.4f C/m^2\n', dP0);
fprintf('  Built-in charge         = %.2e per cm^2\n', n0);

%% 6. Figure 1
figure('Color', 'w');
plot(x*100, n_max, 'LineWidth', 2); hold on;
plot(x0*100, n0, 'o', 'MarkerSize', 9, 'MarkerFaceColor', [0.85 0.33 0.10]);
grid on;
xlabel('Aluminium in the AlGaN layer (%)');
ylabel('Built-in charge (per cm^2)');
title('Step 1A: Built-in charge at the AlGaN/GaN junction');
legend('Liu and Li formulas', 'Prof. Li''s device (Paper 1, 20% Al)', ...
    'Location', 'northwest');