%% Step 3, Part D: How many hours must each charger cut its power?
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% An hour counts as a "power cut" hour when the settled switch temperature
% (Part C) would go above the safe limit of 125 C. In that hour a real
% charger would reduce its power to protect the switch.
% We also count hours above the datasheet maximum of 150 C.
% Then we test our two assumptions:
%   (1) how much hotter the box is in the sun: 0, 10 or 20 C at full sun
%   (2) the heatsink size: 1 to 20 C/W (a higher number means a smaller heatsink)
% Needs: jacobabad_weather.mat (Part B) and switchTemp.m in the same folder.

clear; clc; close all;

%% 1. Weather, charger and switches (same as Part C)
load('jacobabad_weather.mat');          % tPK, Tair, G, wkStart, wkEnd

Vin = 200;  D = 0.5;  f = 100e3;
sunFrac  = min(G/1000, 1);              % 0 at night, 1 at full sun
Psun     = 1000 * sunFrac;              % W from the panels
on       = (Psun >= 50);                % the charger starts at 50 W
Pcharger = Psun .* on;
Iin  = Pcharger / Vin;
Irms = Iin * sqrt(D);

T0 = 25 + 273.15;
gan.name  = 'GaN (GS66508T)';
gan.R25   = 0.050;  gan.alpha = log(0.129/0.050) / log((150 + 273.15)/T0);
gan.Eov   = (11.3 + 2.1) * 1e-6;   gan.Efix = (8.0 + 15.3) * 1e-6;   gan.Rjc = 0.5;

si.name   = 'Silicon (IPB60R045P7)';
si.R25    = 0.038;  si.alpha  = log(0.088/0.038) / log((150 + 273.15)/T0);
si.Eov    = (24.4 + 36.5) * 1e-6;  si.Efix  = (9.4 + 15.3) * 1e-6;   si.Rjc  = 0.62;

Rpad      = 2.3;     % C/W thermal pad
safeLimit = 125;     % C, the charger cuts power above this
dsMax     = 150;     % C, datasheet maximum

%% 2. Base case: light-grey box in the sun (+10 C), heatsink 5 C/W
Tbox   = Tair + 10 * sunFrac;
Tj_gan = switchTemp(gan, Tbox, Iin, Irms, on, f, gan.Rjc + Rpad + 5);
Tj_si  = switchTemp(si,  Tbox, Iin, Irms, on, f, si.Rjc  + Rpad + 5);

fprintf('--- Base case: light-grey box in the sun (+10 C), heatsink 5 C/W ---\n');
fprintf('Hours with the charger working: %d\n', sum(on));
fprintf('%-23s %3d hours above 125 C, %d hours above 150 C\n', [gan.name ':'], ...
    sum(Tj_gan > safeLimit), sum(Tj_gan > dsMax));
fprintf('%-23s %3d hours above 125 C, %d hours above 150 C\n', [si.name ':'], ...
    sum(Tj_si > safeLimit), sum(Tj_si > dsMax));

cut = (Tj_si > safeLimit);
if any(cut)
    cutDays = unique(dateshift(tPK(cut), 'start', 'day'));
    fprintf('Silicon cuts power on %d days, from %s to %s\n', numel(cutDays), ...
        string(cutDays(1), 'dd MMM'), string(cutDays(end), 'dd MMM'));
    fprintf('  May %d h, June %d h, July %d h, August %d h\n', ...
        sum(cut & month(tPK) == 5), sum(cut & month(tPK) == 6), ...
        sum(cut & month(tPK) == 7), sum(cut & month(tPK) == 8));
    fprintf('  Always around midday: at %s(Pakistan time)\n', ...
        sprintf('%02d:00 ', unique(hour(tPK(cut)))));
end

%% 3. Assumption 1: how hot is the box? (heatsink 5 C/W)
boxList  = [0 10 20];
boxNames = {'In the shade (+0 C)', 'Light-grey box in sun (+10 C)', 'Dark box or extra heat (+20 C)'};
hrs = zeros(3, 2);                      % rows: box, columns: GaN, silicon
for b = 1:3
    Tb = Tair + boxList(b) * sunFrac;
    hrs(b, 1) = sum(switchTemp(gan, Tb, Iin, Irms, on, f, gan.Rjc + Rpad + 5) > safeLimit);
    hrs(b, 2) = sum(switchTemp(si,  Tb, Iin, Irms, on, f, si.Rjc  + Rpad + 5) > safeLimit);
end
fprintf('\n--- Assumption 1: how hot is the box? (heatsink 5 C/W) ---\n');
fprintf('%-31s %5s %9s   (hours above 125 C)\n', 'Box (extra heat at full sun)', 'GaN', 'Silicon');
for b = 1:3
    fprintf('%-31s %5d %9d\n', boxNames{b}, hrs(b, 1), hrs(b, 2));
end

%% 4. Assumption 2: the heatsink size (box +10 C)
RhsList = 1:0.25:20;                    % C/W, higher = smaller heatsink
h125 = zeros(numel(RhsList), 2);
h150 = zeros(numel(RhsList), 2);
for k = 1:numel(RhsList)
    Tg = switchTemp(gan, Tbox, Iin, Irms, on, f, gan.Rjc + Rpad + RhsList(k));
    Ts = switchTemp(si,  Tbox, Iin, Irms, on, f, si.Rjc  + Rpad + RhsList(k));
    h125(k, :) = [sum(Tg > safeLimit), sum(Ts > safeLimit)];
    h150(k, :) = [sum(Tg > dsMax),     sum(Ts > dsMax)];
end
ok125 = [max(RhsList(h125(:, 1) == 0)), max(RhsList(h125(:, 2) == 0))];
ok150 = [max(RhsList(h150(:, 1) == 0)), max(RhsList(h150(:, 2) == 0))];
fprintf('\n--- Assumption 2: heatsink size (box +10 C) ---\n');
fprintf('No hours above 125 C as long as the heatsink is at most: GaN %.2f C/W, silicon %.2f C/W\n', ok125);
fprintf('No hours above 150 C as long as the heatsink is at most: GaN %.2f C/W, silicon %.2f C/W\n', ok150);

%% 5. Figure 11
figure('Color', 'w', 'Position', [100 100 1150 480]);
tiledlayout(1, 2, 'TileSpacing', 'compact');

% (a) Power-cut hours for each box
nexttile;
bh = bar(hrs, 'grouped');
bh(1).FaceColor = [0 0.2 0.9];
bh(2).FaceColor = [0.9 0.1 0.1];
for j = 1:2
    text(bh(j).XEndPoints, bh(j).YEndPoints, string(bh(j).YData), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
end
xticks(1:3);
xticklabels({'Shade (+0 °C)', 'Light grey (+10 °C)', 'Dark (+20 °C)'});
xlabel('Box: extra heat inside at full sun');
ylabel('Hours above the 125 °C safe limit');
title('Hours of power cuts, summer 2024 (heatsink 5 °C/W)');
legend('GaN switch', 'Silicon switch', 'Location', 'northwest');
grid on;

% (b) Power-cut hours against heatsink size
nexttile;
plot(RhsList, h125(:, 1), 'b-', 'LineWidth', 2); hold on;
plot(RhsList, h125(:, 2), 'r-', 'LineWidth', 2);
xline(5, ':k', 'Our heatsink (5 °C/W)', 'LineWidth', 1.5);
grid on;
xlabel('Heatsink thermal resistance (°C/W)   \rightarrow   smaller heatsink');
ylabel('Hours above the 125 °C safe limit');
title('Smaller heatsink, more power cuts (box +10 °C)');
legend(sprintf('GaN switch (no cuts up to %.2f °C/W)', ok125(1)), ...
       sprintf('Silicon switch (no cuts up to %.2f °C/W)', ok125(2)), ...
       'Location', 'northwest');

sgtitle('Step 3D: How many hours must each charger cut its power? (Jacobabad, May to Aug 2024)');
