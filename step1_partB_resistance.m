%% Step 1, Part B: Resistance of Prof. Li's switch at room temperature
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Electron numbers: from Part A2 (model, and estimate from Paper 1 measurements).
% Device size, contact resistance and measured on-resistance: M. Kumar et al.
%   (X. Li group), Appl. Phys. Lett. 126, 213505 (2025), Fig. 1(a) and Table I.
% Typical room-temperature mobility of conventional AlGaN/GaN (about 1500 cm^2/Vs):
%   reported as the typical value for AlGaN/GaN HEMTs on relaxed GaN in
%   Appl. Phys. Lett. (2024), NSF PAR 10550029 (AlN/GaN/AlN HEMT study).

clear; clc; close all;

q = 1.602176634e-19;          % charge of one electron (C)

%% 1. Number of electrons in the sheet, from Part A2 (per cm^2)
ns_model = 9.33e12;           % our model
ns_meas  = 1.25e13;           % from Paper 1 measurements (Cox x |VTH| / q)

%% 2. Device size and contacts (Paper 1)
L_SG = 2;  L_G = 2;  L_GD = 14;          % source-gate, gate, gate-drain lengths (um)
L_mm = (L_SG + L_G + L_GD) / 1000;       % total length of the "road": 18 um = 0.018 mm
Rc   = 1;                                % resistance of each contact (ohm*mm)
Ron_measured = 10;                       % measured on-resistance, 25 C (ohm*mm), Table I

%% 3. Speed of the electrons (mobility) at room temperature
mu = 1500;                               % typical value for AlGaN/GaN, cm^2/(V s)

%% 4. Resistance formulas
% Sheet resistance: resistance of one square piece of the electron sheet (ohm per square)
Rsh = @(ns, mu) 1 ./ (q .* ns .* mu);

% On-resistance per mm of width = two contacts + the 18 um long road
Ron = @(ns, mu) 2*Rc + Rsh(ns, mu) .* L_mm;

%% 5. Results at room temperature with mu = 1500
fprintf('Typical electron speed (mobility) used = %d cm^2/Vs\n\n', mu);

fprintf('With our model (%.2e electrons per cm^2):\n', ns_model);
fprintf('  Sheet resistance = %.0f ohm per square\n', Rsh(ns_model, mu));
fprintf('  On-resistance    = %.1f ohm*mm\n\n', Ron(ns_model, mu));

fprintf('With the estimate from Paper 1 (%.2e electrons per cm^2):\n', ns_meas);
fprintf('  Sheet resistance = %.0f ohm per square\n', Rsh(ns_meas, mu));
fprintf('  On-resistance    = %.1f ohm*mm\n\n', Ron(ns_meas, mu));

fprintf('Measured by Prof. Li''s lab (Paper 1, 25 C) = %.0f ohm*mm\n\n', Ron_measured);

%% 6. Working backwards: what electron speed would match the measurement exactly?
mu_need = @(ns) 1 ./ (q .* ns .* ((Ron_measured - 2*Rc) / L_mm));
fprintf('Mobility needed to match exactly:\n');
fprintf('  With our model ns      = %.0f cm^2/Vs\n', mu_need(ns_model));
fprintf('  With Paper 1 estimate  = %.0f cm^2/Vs\n', mu_need(ns_meas));

%% 7. Figure 3: resistance against electron speed
mu_range = linspace(800, 2200, 200);
figure('Color', 'w');
plot(mu_range, Ron(ns_model, mu_range), 'LineWidth', 2); hold on;
plot(mu_range, Ron(ns_meas,  mu_range), 'LineWidth', 2);
yline(Ron_measured, '--k', 'Measured by Prof. Li''s lab (10 \Omega\cdotmm)', ...
    'LineWidth', 1.5, 'LabelHorizontalAlignment', 'left');
xline(mu, ':', 'Typical AlGaN/GaN (1500)', 'LineWidth', 1.5);
grid on;
xlabel('Electron speed: mobility (cm^2/(V\cdot s))');
ylabel('On-resistance (\Omega\cdotmm)');
title('Step 1B: Resistance of Prof. Li''s switch at 25 °C');
legend('Our model (9.3\times10^{12} cm^{-2})', ...
    'Paper 1 estimate (1.25\times10^{13} cm^{-2})', ...
    'Location', 'northeast');
ylim([4 16]);