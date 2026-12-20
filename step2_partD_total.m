%% Step 2, Part D: Total waste against switching speed
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Total switch loss = ON loss (Part 2B) + flip loss (Part 2C) x flips per second.
% ON loss: effective current 3.54 A; datasheet RDS(on) at 25 C and 150 C with the
%   Step 1C heat rule (GaN alpha 2.71, silicon alpha 2.40).
% Flip loss per on-off cycle (Part 2C, 400 V, 5 A): GaN 36.7 uJ, silicon 85.6 uJ.
%   Cautious case: silicon's turn-on and turn-off overlap energies halved.
% Simplification: the flip energy is kept the same at all temperatures
%   (GS66508T datasheet switching times change only a little between 25 C and 125 C).

clear; clc; close all;

%% 1. ON loss (Part 2B)
Irms = 5 * sqrt(0.5);                      % effective switch current (A)
T0   = 25 + 273.15;
alpha_gan = log(0.129/0.050) / log((150 + 273.15)/T0);
alpha_si  = log(0.088/0.038) / log((150 + 273.15)/T0);
R_gan = @(Tj) 0.050 * ((Tj + 273.15)/T0).^alpha_gan;
R_si  = @(Tj) 0.038 * ((Tj + 273.15)/T0).^alpha_si;

%% 2. Flip loss per on-off cycle (Part 2C), in joules
E_gan     = (11.3 + 2.1 + 8.0 + 15.3) * 1e-6;                 % 36.7 uJ
E_si      = (24.4 + 36.5 + 9.4 + 15.3) * 1e-6;                % 85.6 uJ
E_si_half = (0.5*(24.4 + 36.5) + 9.4 + 15.3) * 1e-6;          % cautious case

%% 3. Total loss = ON loss + flip energy x flips per second
P_gan     = @(f, Tj) Irms^2 * R_gan(Tj) + E_gan     * f;
P_si      = @(f, Tj) Irms^2 * R_si(Tj)  + E_si      * f;
P_si_half = @(f, Tj) Irms^2 * R_si(Tj)  + E_si_half * f;

% Speed where both chargers waste the same (below it silicon wins, above it GaN wins)
cross = @(Tj, Esi) Irms^2 * (R_gan(Tj) - R_si(Tj)) / (Esi - E_gan);

%% 4. Print the results
for Tj = [25 125]
    fprintf('Switch temperature %d C: total switch loss (W)\n', Tj);
    fprintf('   Speed       GaN     Silicon   Silicon (cautious)\n');
    for f = [20e3 50e3 100e3 200e3]
        fprintf('  %4.0f kHz   %5.2f    %5.2f      %5.2f\n', ...
            f/1e3, P_gan(f, Tj), P_si(f, Tj), P_si_half(f, Tj));
    end
    fprintf('  GaN starts to win above: %.1f kHz (cautious case: %.1f kHz)\n\n', ...
        cross(Tj, E_si)/1e3, cross(Tj, E_si_half)/1e3);
end

f_use = 100e3;
fprintf('Speed chosen for Step 3: %.0f kHz\n', f_use/1e3);
fprintf('  At 125 C: GaN %.1f W, silicon %.1f W (cautious %.1f W)\n', ...
    P_gan(f_use,125), P_si(f_use,125), P_si_half(f_use,125));
fprintf('  Share of the 1 kW wasted in the switch: GaN %.2f %%, silicon %.2f %%\n', ...
    100*P_gan(f_use,125)/1000, 100*P_si(f_use,125)/1000);

%% 5. Figure 8: total switch loss against switching speed
f = linspace(10e3, 200e3, 300);
figure('Color', 'w', 'Position', [100 100 1100 450]);
tiledlayout(1, 2, 'TileSpacing', 'compact');
for k = 1:2
    Tj = [25 125];  Tj = Tj(k);
    nexttile;
    plot(f/1e3, P_gan(f, Tj), 'LineWidth', 2); hold on;
    plot(f/1e3, P_si(f, Tj), 'LineWidth', 2);
    plot(f/1e3, P_si_half(f, Tj), '--', 'LineWidth', 2);
    xline(f_use/1e3, ':', '100 kHz (used in Step 3)', 'LineWidth', 1.5);
    grid on;
    xlabel('Switching speed (kHz, thousand flips per second)');
    ylabel('Total switch loss (W)');
    title(sprintf('Switch at %d °C', Tj));
    legend('GaN (GS66508T)', 'Silicon (IPB60R045P7)', 'Silicon, cautious case', ...
        'Location', 'northwest');
end
sgtitle('Step 2D: Total waste in the switch of a 1 kW solar charger');