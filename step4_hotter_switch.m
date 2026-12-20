%% Step 4: What if the switch could handle much more heat?
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Question: if the switch can safely run hotter, how small can the heatsink get?
% For each safe limit (125, 150, 200, 250 C) we find the smallest heatsink
% (the highest C/W) that never needs to cut power in the Jacobabad summer.
% Silicon is rated only to 150 C, so it is tested at 125 and 150 C only.
% Above 150 C, two versions for GaN:
%   (a) the commercial switch keeps its own growth (alpha 2.71, pessimistic)
%   (b) Prof. Li's measured growth (Paper 1, Table I, alpha 2.03, as in Step 1C)
% Box: light grey in the sun (+10 C at full sun), as in the Step 3 base case.
% Flip energy is kept the same at all temperatures (as in Steps 2 and 3).
% Needs: jacobabad_weather.mat (Step 3B) and the NEW switchTemp.m in the same folder.

clear; clc; close all;

%% 1. Weather, charger and switches (same as Step 3)
load('jacobabad_weather.mat');          % tPK, Tair, G, wkStart, wkEnd

Vin = 200;  D = 0.5;  f = 100e3;
sunFrac  = min(G/1000, 1);
Psun     = 1000 * sunFrac;
on       = (Psun >= 50);
Pcharger = Psun .* on;
Iin  = Pcharger / Vin;
Irms = Iin * sqrt(D);
Tbox = Tair + 10 * sunFrac;
Rpad = 2.3;

T0 = 25 + 273.15;
gan.name  = 'GaN, commercial growth';
gan.R25   = 0.050;  gan.alpha = log(0.129/0.050) / log((150 + 273.15)/T0);
gan.Eov   = (11.3 + 2.1) * 1e-6;   gan.Efix = (8.0 + 15.3) * 1e-6;   gan.Rjc = 0.5;

si.name   = 'Silicon';
si.R25    = 0.038;  si.alpha  = log(0.088/0.038) / log((150 + 273.15)/T0);
si.Eov    = (24.4 + 36.5) * 1e-6;  si.Efix  = (9.4 + 15.3) * 1e-6;   si.Rjc  = 0.62;

%% 2. Prof. Li's resistance growth (Paper 1, Table I; same fit as Step 1C)
T_K  = [25 100 200 300 400] + 273.15;
road = [10 15 25 31 42] - 2*1;          % total minus the two 1 ohm.mm contacts
X = log(T_K / T0);
Y = log(road / road(1));
alphaLi = sum(X.*Y) / sum(X.^2);

ganLi = gan;
ganLi.name     = 'GaN, Prof. Li''s growth';
ganLi.alphaHot = alphaLi;               % used only above 150 C
fprintf('Growth above 150 C: commercial alpha %.2f, Prof. Li''s alpha %.2f\n\n', gan.alpha, alphaLi);

%% 3. For each safe limit, find the smallest heatsink with no power cuts
limits   = [125 150 200 250];
switches = {si, gan, ganLi};
best   = NaN(3, 4);     % heatsink C/W   (rows: silicon, GaN commercial, GaN Li)
peakW  = NaN(3, 4);     % highest switch waste in the summer (W)
wasteE = NaN(3, 4);     % switch waste over the whole summer (kWh)
for r = 1:3
    for c = 1:4
        if r == 1 && limits(c) > 150
            continue;                   % silicon is rated only to 150 C
        end
        s = switches{r};
        best(r, c) = smallestHeatsink(s, limits(c), Tbox, Iin, Irms, on, f, Rpad);
        [~, P] = switchTemp(s, Tbox, Iin, Irms, on, f, s.Rjc + Rpad + best(r, c));
        peakW(r, c)  = max(P);
        wasteE(r, c) = sum(P) / 1000;   % each value lasts 1 hour: Wh -> kWh
    end
end

%% 4. Print the results
fprintf('--- Smallest heatsink with no power cuts all summer (box +10 C) ---\n');
fprintf('(heatsink thermal resistance in C/W: higher = smaller heatsink)\n');
fprintf('%-26s', 'Safe limit');  fprintf('%7d C', limits);  fprintf('\n');
names = {'Silicon', 'GaN, commercial growth', 'GaN, Prof. Li''s growth'};
for r = 1:3
    fprintf('%-26s', names{r});
    for c = 1:4
        if isnan(best(r, c))
            fprintf('%9s', 'n/a');
        else
            fprintf('%9.2f', best(r, c));
        end
    end
    fprintf('\n');
end
fprintf('\nCompared with silicon at 125 C (%.2f C/W), GaN at 250 C can use a heatsink\n', best(1, 1));
fprintf('with %.1f to %.1f times the thermal resistance.\n', best(2, 4)/best(1, 1), best(3, 4)/best(1, 1));

Echarged = sum(Pcharger) / 1000;        % kWh charged over the summer
fprintf('\n--- The cost of running hotter (GaN, Prof. Li''s growth) ---\n');
fprintf('Safe limit   Peak waste   Summer waste in the switch\n');
for c = 1:4
    fprintf('%5d C      %5.2f W      %.2f kWh (%.2f%% of %.0f kWh charged)\n', ...
        limits(c), peakW(3, c), wasteE(3, c), 100*wasteE(3, c)/Echarged, Echarged);
end
fprintf('Silicon at 125 C: %.2f W peak, %.2f kWh (%.2f%%)\n', ...
    peakW(1, 1), wasteE(1, 1), 100*wasteE(1, 1)/Echarged);

%% 5. Figure 12
figure('Color', 'w', 'Position', [100 100 1000 550]);
xregion(2.5, 4.5, 'FaceColor', [0.85 0.85 0.85], 'FaceAlpha', 0.4); hold on;
bh = bar(best', 'grouped');
bh(1).FaceColor = [0.90 0.10 0.10];
bh(2).FaceColor = [0.55 0.70 1.00];
bh(3).FaceColor = [0.00 0.20 0.90];
for j = 1:3
    for c = 1:4
        if ~isnan(best(j, c))
            text(bh(j).XEndPoints(c), bh(j).YEndPoints(c), sprintf('%.2f', best(j, c)), ...
                'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 9);
        end
    end
end
text(3.5, 32, 'What if (silicon is rated only to 150 °C)', 'HorizontalAlignment', 'center');
xticks(1:4);
xticklabels({'125 °C', '150 °C', '200 °C', '250 °C'});
xlabel('Safe limit of the switch');
ylabel({'Heatsink with no power cuts (°C/W)', 'higher = smaller heatsink'});
ylim([0 34]);  grid on;
legend(bh, {'Silicon (IPB60R045P7)', 'GaN, commercial growth above 150 °C', ...
            'GaN, Prof. Li''s growth above 150 °C'}, 'Location', 'northwest');
title('Step 4: If the switch can run hotter, the heatsink can be smaller (Jacobabad, summer 2024)');

%% Local function
function Rhs = smallestHeatsink(s, limit, Tbox, Iin, Irms, on, f, Rpad)
% Highest heatsink resistance (in 0.25 C/W steps) with no hour above the limit.
% It starts with a big heatsink (1 C/W) and makes it smaller until the
% next step would cause a power cut.
step = 0.25;
Rhs  = 1;
while true
    Tj = switchTemp(s, Tbox, Iin, Irms, on, f, s.Rjc + Rpad + Rhs + step);
    if any(Tj > limit)
        return;
    end
    Rhs = Rhs + step;
end
end
