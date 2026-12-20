%% Step 2, Part B: Waste while the switch is ON (conduction loss)
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Charger (Part 2A, Option A): 1 kW boost converter, 200 V in, 400 V out,
%   one switch (GaN or silicon) and the same SiC Schottky diode in both chargers.
% GaN switch: GaN Systems GS66508T datasheet (Rev 200227):
%   RDS(on) 50 mOhm typical at 25 C, 129 mOhm typical at 150 C.
% Silicon switch: Infineon IPB60R045P7 datasheet:
%   RDS(on) 38 mOhm typical at 25 C, 88 mOhm typical at 150 C.
% Heat rule from Step 1C: R(T) = R(25 C) x (T/T0)^alpha, with T in Kelvin.

clear; clc; close all;

%% 1. Charger design (Part 2A)
P    = 1000;               % power from the solar panels (W)
Vin  = 200;                % voltage from the panels (V)
Vout = 400;                % output voltage (V)

Iin  = P / Vin;            % current from the panels: 5 A (losses ignored here)
D    = 1 - Vin/Vout;       % share of time the switch is ON: 0.5
Irms = Iin * sqrt(D);      % "effective" current through the switch (A)
% Simplification: the small ripple in the coil current is ignored.

%% 2. Switch resistance against temperature (datasheets + Step 1C rule)
T0 = 25 + 273.15;                          % 25 C in Kelvin

R25_gan = 0.050;  R150_gan = 0.129;        % GaN (ohm)
R25_si  = 0.038;  R150_si  = 0.088;        % silicon (ohm)

alpha_gan = log(R150_gan/R25_gan) / log((150 + 273.15)/T0);
alpha_si  = log(R150_si /R25_si ) / log((150 + 273.15)/T0);

R_gan = @(Tj) R25_gan * ((Tj + 273.15)/T0).^alpha_gan;
R_si  = @(Tj) R25_si  * ((Tj + 273.15)/T0).^alpha_si;

%% 3. Conduction loss = (effective current)^2 x resistance
Pcond_gan = @(Tj) Irms^2 * R_gan(Tj);
Pcond_si  = @(Tj) Irms^2 * R_si(Tj);

%% 4. Print the results
fprintf('Charger: %d W, %d V in, %d V out\n', P, Vin, Vout);
fprintf('  Current from panels      = %.1f A\n', Iin);
fprintf('  Switch ON share of time  = %.0f %%\n', 100*D);
fprintf('  Effective switch current = %.2f A\n\n', Irms);

fprintf('Heat exponent alpha: GaN = %.2f, silicon = %.2f\n\n', alpha_gan, alpha_si);

fprintf('Switch temp   GaN: R (mOhm)   loss (W)   |   Silicon: R (mOhm)   loss (W)\n');
for Tj = [25 75 125 150]
    fprintf('   %3d C         %6.1f       %5.2f    |           %6.1f        %5.2f\n', ...
        Tj, 1000*R_gan(Tj), Pcond_gan(Tj), 1000*R_si(Tj), Pcond_si(Tj));
end

%% 5. Figure 6: conduction loss against switch temperature
Tj = linspace(25, 150, 200);
figure('Color', 'w');
plot(Tj, Pcond_gan(Tj), 'LineWidth', 2); hold on;
plot(Tj, Pcond_si(Tj),  'LineWidth', 2);
grid on;
xlabel('Switch temperature (°C)');
ylabel('Conduction loss (W)');
title('Step 2B: Waste while the switch is ON (1 kW charger)');
legend('GaN (GS66508T)', 'Silicon (IPB60R045P7)', 'Location', 'northwest');