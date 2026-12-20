%% Step 1, Part A2: Real number of electrons in the sheet (2DEG)
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Built-in charge (Part A1): K. Liu and X. Li, arXiv:1808.07211 (2018), Eqs. (1), (4), (5), (11), (12).
% Electron sheet model: O. Ambacher et al., J. Appl. Phys. 87, 334 (2000).
% Material values: GaN and AlN values listed in Table S1 of arXiv:2502.13809 (2025),
%   taken there from I. Vurgaftman and J. R. Meyer, J. Appl. Phys. 94, 3675 (2003), and other sources.
% Device and measurements: M. Kumar et al. (X. Li group), Appl. Phys. Lett. 126, 213505 (2025).

clear; clc; close all;

%% 1. Physical constants
q    = 1.602176634e-19;     % charge of one electron (C)
eps0 = 8.8541878128e-12;    % permittivity of free space (F/m)
hbar = 1.054571817e-34;     % reduced Planck constant (J s)
m0   = 9.1093837015e-31;    % mass of a free electron (kg)

%% 2. Part A1 again: built-in charge at the AlGaN/GaN junction
a_GaN   = 3.189;  a_AlN   = 3.112;   % lattice constant (Angstrom)
C13_GaN = 106;    C13_AlN = 108;     % elastic constant C13 (GPa)
C33_GaN = 398;    C33_AlN = 373;     % elastic constant C33 (GPa)

Psp   = @(x)  0.0072*x.^2 - 0.0127*x + 1.3389;    % Liu and Li, Eq. (1)
e33   = @(x)  0.3949*x.^2 + 0.6324*x + 0.6149;    % Eq. (4)
e31   = @(x) -0.0573*x.^2 - 0.2536*x - 0.3582;    % Eq. (5)
a     = @(x) x*a_AlN   + (1-x)*a_GaN;
C13   = @(x) x*C13_AlN + (1-x)*C13_GaN;
C33   = @(x) x*C33_AlN + (1-x)*C33_GaN;
e_eff = @(x) 2*(e31(x) - Psp(x) - (C13(x)./C33(x)).*e33(x));   % Eq. (11)

sigma = @(x) -((Psp(x) - Psp(0)) + e_eff(x).*((a_GaN - a(x))./a(x)));   % Eq. (12), C/m^2

%% 3. Extra material values needed for Part A2 (AlGaN = mix of AlN and GaN)
epsr  = @(x) 8.90*(1-x) + 8.50*x;                   % dielectric constant
phib  = @(x) 1.11*(1-x) + 3.40*x;                   % surface barrier height (eV)
Eg    = @(x) 3.51*(1-x) + 6.25*x - 0.7*x.*(1-x);    % bandgap (eV)
Ev    = @(x) -0.726*(1-x) - 1.526*x;                % valence band edge (eV)
dEc   = @(x) (Ev(x) + Eg(x)) - (Ev(0) + Eg(0));     % step in the conduction band (eV)
mstar = 0.20*m0;                                    % electron effective mass in GaN
d     = 21e-9;                                      % AlGaN thickness in Paper 1 (m)

%% 4. Ambacher model: balance between built-in charge and electrons in the sheet
% Energy of the electrons squeezed into the thin sheet (Fermi level), in joules
EF = @(ns, x) (9*pi*hbar*q^2*ns ./ (8*eps0*epsr(x)*sqrt(8*mstar))).^(2/3) ...
    + pi*hbar^2/mstar*ns;

% The correct electron number ns makes this equal to zero
balance = @(ns, x) ns - ( sigma(x)/q ...
    - eps0*epsr(x)/(d*q^2) * (q*phib(x) + EF(ns, x) - q*dEc(x)) );

%% 5. Solve for aluminium from 10% to 40%
x  = linspace(0.10, 0.40, 31);
ns = zeros(size(x));
for i = 1:numel(x)
    ns(i) = fzero(@(n) balance(n, x(i)), [1e14 1e18]);   % electrons per m^2
end
ns_cm   = ns / 1e4;                  % electrons per cm^2
nmax_cm = sigma(x) / q / 1e4;        % built-in charge from Part A1, per cm^2

% Prof. Li's device in Paper 1: 20% aluminium
x0      = 0.20;
nmax0   = sigma(x0) / q / 1e4;
ns0     = fzero(@(n) balance(n, x0), [1e14 1e18]) / 1e4;

%% 6. Cross-check with Paper 1's own measurements (control sample, 25 C)
% To switch this normally-on transistor off, the gate must push out all the electrons
% under it. Charge pushed out = gate capacitance x voltage needed.
Cox      = 372e-9;   % gate capacitance, F/cm^2 (Paper 1, control sample, room temperature)
VTH      = -5.37;    % threshold voltage, V (Paper 1, Table I, control sample, 25 C)
ns_check = Cox * abs(VTH) / q;       % electrons per cm^2

fprintf('Prof. Li''s device (Paper 1): 20%% aluminium, 21 nm AlGaN\n');
fprintf('  Built-in charge (Part A1)        = %.2e per cm^2\n', nmax0);
fprintf('  Electrons in the sheet (model)   = %.2e per cm^2\n', ns0);
fprintf('  Share of the charge that fills   = %.0f %%\n\n', 100*ns0/nmax0);
fprintf('Cross-check from Paper 1 measurements (Cox x |VTH| / q):\n');
fprintf('  Electrons in the sheet (measured) = %.2e per cm^2\n', ns_check);
fprintf('  Model vs measurement difference   = %.0f %%\n', 100*(ns0 - ns_check)/ns_check);

%% 7. Figure 2
figure('Color', 'w');
plot(x*100, nmax_cm, '--', 'LineWidth', 1.5); hold on;
plot(x*100, ns_cm, 'LineWidth', 2);
plot(x0*100, ns0, 'o', 'MarkerSize', 9, 'MarkerFaceColor', [0.85 0.33 0.10]);
plot(x0*100, ns_check, 'p', 'MarkerSize', 14, 'MarkerFaceColor', [0.47 0.67 0.19]);
grid on;
xlabel('Aluminium in the AlGaN layer (%)');
ylabel('Per cm^2');
title('Step 1A2: Electrons in the sheet (21 nm AlGaN)');
legend('Built-in charge (Part A1, upper limit)', ...
    'Electrons in the sheet (model)', ...
    'Model: Prof. Li''s device (20% Al)', ...
    'From Paper 1 measurement (C_{ox}|V_{TH}|/q)', ...
    'Location', 'northwest');