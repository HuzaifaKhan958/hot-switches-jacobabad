%% Step 3, Part C: How hot do the switches get, hour by hour?
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Switch temperature = air inside the box + heat from the switch's own waste
%   Tj   = Tbox + Ploss x Rth
%   Tbox = outside air + box rise (10 C at full sun, smaller when the sun is weaker)
%   Rth  = junction-to-case (datasheet) + thermal pad 2.3 C/W + heatsink 5 C/W
% Charger (Step 2): 1 kW boost, 200 V in, 400 V out, 100 kHz.
%   The panels give 1 kW at 1000 W/m^2, and the power follows the sunlight.
%   The charger starts only when the panels give at least 50 W. Below that,
%   the fixed flip losses would eat most of the power, so it stays off.
% Waste (Step 2): ON loss = Irms^2 x R(Tj). Flip loss = E x f, where the
%   overlap part of E grows with the current and the Eoss + diode part does not.
% Sunlight at a given hour is the average of the hour before it (Part B);
%   we pair it with the air temperature at the end of that hour.
% Needs: jacobabad_weather.mat (Part B) and switchTemp.m in the same folder.

clear; clc; close all;

%% 1. Load the weather from Part B
load('jacobabad_weather.mat');          % tPK, Tair, G, wkStart, wkEnd

%% 2. The charger (Step 2)
Vin = 200;  D = 0.5;  f = 100e3;
Psun     = 1000 * min(G/1000, 1);       % W from the panels (never above 1 kW)
on       = (Psun >= 50);                % the charger starts at 50 W (our choice)
Pcharger = Psun .* on;                  % W, 0 when the charger is off
Iin  = Pcharger / Vin;                  % A, switch current
Irms = Iin * sqrt(D);                   % A, effective switch current

%% 3. The two switches (Steps 1 and 2)
T0 = 25 + 273.15;
gan.name  = 'GaN (GS66508T)';
gan.R25   = 0.050;                                      % ohm at 25 C
gan.alpha = log(0.129/0.050) / log((150 + 273.15)/T0);  % heat rule, Step 1C
gan.Eov   = (11.3 + 2.1) * 1e-6;    % J, turn-on + turn-off overlap at 5 A
gan.Efix  = (8.0 + 15.3) * 1e-6;    % J, Eoss + diode charge (same at any current)
gan.Rjc   = 0.5;                    % C/W, junction to case (datasheet)

si.name   = 'Silicon (IPB60R045P7)';
si.R25    = 0.038;
si.alpha  = log(0.088/0.038) / log((150 + 273.15)/T0);
si.Eov    = (24.4 + 36.5) * 1e-6;
si.Efix   = (9.4 + 15.3) * 1e-6;
si.Rjc    = 0.62;

%% 4. The box and the cooling (our assumptions, the same for both switches)
Rpad    = 2.3;    % C/W, thermal pad (GaN Systems GN002 example, Gap Pad 3000S30)
Rhs     = 5.0;    % C/W, small heatsink in still air (about 50 x 50 x 20 mm)
boxRise = 10;     % C, how much hotter the box air is at full sun
Tbox    = Tair + boxRise * min(G/1000, 1);

Rth_gan = gan.Rjc + Rpad + Rhs;
Rth_si  = si.Rjc  + Rpad + Rhs;

%% 5. The loop, for every hour of the summer
[Tj_gan, P_gan, n_gan] = switchTemp(gan, Tbox, Iin, Irms, on, f, Rth_gan);
[Tj_si,  P_si,  n_si ] = switchTemp(si,  Tbox, Iin, Irms, on, f, Rth_si);
fprintf('Loop settled after %d rounds (GaN) and %d rounds (silicon)\n\n', n_gan, n_si);

%% 6. The hottest hour for each switch
fprintf('--- The hottest hour for each switch ---\n');
names = {gan.name, si.name};
Tjs   = {Tj_gan, Tj_si};
Ps    = {P_gan, P_si};
Rths  = [Rth_gan, Rth_si];
for k = 1:2
    [TjMax, i] = max(Tjs{k});
    fprintf('%s: %.1f C on %s\n', names{k}, TjMax, string(tPK(i), 'dd MMM, HH:mm'));
    fprintf('   outside air %.1f C + box rise %.1f C + heat from its own waste %.1f C\n', ...
        Tair(i), Tbox(i) - Tair(i), Ps{k}(i) * Rths(k));
    fprintf('   (charger power %.0f W, switch waste %.2f W, cooling %.2f C/W)\n', ...
        Pcharger(i), Ps{k}(i), Rths(k));
end

%% 7. Check: do the 3-hour steps in the ERA5 air temperature matter?
TairSmooth = movmean(Tair, 3);                         % 3-hour average
TboxSmooth = TairSmooth + boxRise * min(G/1000, 1);
Tj_gan_s = switchTemp(gan, TboxSmooth, Iin, Irms, on, f, Rth_gan);
Tj_si_s  = switchTemp(si,  TboxSmooth, Iin, Irms, on, f, Rth_si);
fprintf('\nCheck with smoothed air (3-hour average):\n');
fprintf('   hottest GaN switch %.1f C (was %.1f C), hottest silicon switch %.1f C (was %.1f C)\n', ...
    max(Tj_gan_s), max(Tj_gan), max(Tj_si_s), max(Tj_si));

%% 8. Figure 10: the hottest week
wk = (tPK >= wkStart) & (tPK < wkEnd + days(1));
figure('Color', 'w', 'Position', [100 100 1100 700]);
tiledlayout(2, 1, 'TileSpacing', 'compact');

% (a) Temperatures
nexttile;
plot(tPK(wk), Tj_si(wk),  'r-', 'LineWidth', 2); hold on;
plot(tPK(wk), Tj_gan(wk), 'b-', 'LineWidth', 2);
plot(tPK(wk), Tbox(wk), '-',  'Color', [0.45 0.45 0.45], 'LineWidth', 1);
plot(tPK(wk), Tair(wk), ':',  'Color', [0.45 0.45 0.45], 'LineWidth', 1.5);
yline(150, '--k', 'Datasheet maximum: 150 °C');
yline(125, '--', 'Safe limit: 125 °C', 'Color', [0.85 0.33 0.10]);
grid on;  ylim([20 165]);
ylabel('Temperature (°C)');
title(sprintf('Switch temperature during the hottest week (%s to %s)', ...
      string(wkStart, 'dd MMM'), string(wkEnd, 'dd MMM yyyy')));
legend('Silicon switch', 'GaN switch', 'Air inside the box', 'Outside air', ...
       'Location', 'southoutside', 'NumColumns', 4);

% (b) Waste heat
nexttile;
plot(tPK(wk), P_si(wk),  'r-', 'LineWidth', 2); hold on;
plot(tPK(wk), P_gan(wk), 'b-', 'LineWidth', 2);
grid on;
ylabel('Switch waste (W)');
title('Heat made by each switch (100 kHz, up to 1 kW of charging)');
legend('Silicon switch', 'GaN switch', 'Location', 'southoutside', 'NumColumns', 2);

sgtitle('Step 3C: How hot do the switches get in a Jacobabad heatwave?');
