%% Step 3, Part B: Read and check the Jacobabad weather data
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Data: ERA5 hourly time-series data on single levels (Copernicus Climate
%   Change Service, licence CC-BY, doi 10.24381/1cf1ad76).
%   Nearest ERA5 grid point to Jacobabad: 28.25 N, 68.50 E.
%   1 May to 31 Aug 2024, one row per hour, times in UTC.
% t2m  = air temperature 2 m above the ground, in kelvin (value at that moment).
% ssrd = sunlight energy that reached the ground during the hour that ENDS
%        at that time, in J/m^2. Dividing by 3600 s gives the average power
%        over that hour, in W/m^2.
% Pakistan time = UTC + 5 hours (Pakistan does not use daylight saving).

clear; clc; close all;

%% 1. Read the file (keep the CSV in the same folder as this script)
opts = detectImportOptions('jacobabad_era5_2024.csv');
opts = setvartype(opts, 'valid_time', 'string');    % read the time as text first
W = readtable('jacobabad_era5_2024.csv', opts);

%% 2. Change the time and the units
tUTC = datetime(W.valid_time, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
tPK  = tUTC + hours(5);          % Pakistan time
Tair = W.t2m - 273.15;           % kelvin -> degrees Celsius
G    = W.ssrd / 3600;            % J/m^2 in one hour -> average W/m^2 over that hour

%% 3. Health checks
fprintf('--- Health checks ---\n');
fprintf('Rows: %d (expected 123 days x 24 hours = 2952)\n', height(W));
fprintf('Missing values: %d\n', sum(ismissing(W), 'all'));
fprintf('Gaps in time: %d\n', sum(diff(tUTC) ~= hours(1)));
fprintf('Negative sunlight values: %d\n', sum(G < 0));
fprintf('Grid point used: %.2f N, %.2f E\n\n', W.latitude(1), W.longitude(1));

%% 4. The summer in numbers
[Tmax, iT] = max(Tair);
[Gmax, iG] = max(G);
fprintf('--- Summer 2024 in numbers ---\n');
fprintf('Hottest hour:  %.1f C on %s (Pakistan time)\n', Tmax, string(tPK(iT), 'dd MMM, HH:mm'));
fprintf('Strongest sun: %.0f W/m^2 on %s, between %s and %s\n', Gmax, ...
    string(tPK(iG), 'dd MMM'), string(tPK(iG) - hours(1), 'HH:mm'), string(tPK(iG), 'HH:mm'));
fprintf('Hours at 40 C or more: %d\n', sum(Tair >= 40));
fprintf('Hours at 45 C or more: %d\n', sum(Tair >= 45));
fprintf('Station check: PMD reported 52 C in Jacobabad (Dawn, 27 May 2024).\n');
fprintf('  ERA5''s hottest hour is %.1f C, about %.0f C lower.\n\n', Tmax, 52 - Tmax);

%% 5. Day by day (only full days in Pakistan time: 2 May to 31 Aug)
dayOf = dateshift(tPK, 'start', 'day');           % the date of each hour
[grp, dayList] = findgroups(dayOf);
TmaxDay = splitapply(@max,   Tair, grp);          % hottest hour of each day
TminDay = splitapply(@min,   Tair, grp);          % coolest hour of each day
Eday    = splitapply(@sum,   G,    grp) / 1000;   % sun energy per day, kWh/m^2
nHours  = splitapply(@numel, Tair, grp);
isFull  = (nHours == 24);
dayList = dayList(isFull);  TmaxDay = TmaxDay(isFull);
TminDay = TminDay(isFull);  Eday    = Eday(isFull);

fprintf('--- Month by month (full days only) ---\n');
fprintf('Month   Avg daily max   Avg daily min   Avg sun energy\n');
for m = 5:8
    k = (month(dayList) == m);
    fprintf('%s        %4.1f C          %4.1f C        %3.1f kWh/m^2 per day\n', ...
        string(dayList(find(k, 1)), 'MMM'), mean(TmaxDay(k)), mean(TminDay(k)), mean(Eday(k)));
end

% Hottest week: the 7 days in a row with the highest average daily max
weekAvg = movmean(TmaxDay, [6 0]);                % each day and the 6 days before it
[weekMax, iw] = max(weekAvg);
wkStart = dayList(iw - 6);
wkEnd   = dayList(iw);
fprintf('\nHottest week: %s to %s (average daily max %.1f C)\n', ...
    string(wkStart, 'dd MMM'), string(wkEnd, 'dd MMM'), weekMax);

% Save the weather for Part 3C
save('jacobabad_weather.mat', 'tPK', 'Tair', 'G', 'wkStart', 'wkEnd');
fprintf('Saved jacobabad_weather.mat for Part 3C.\n');

%% 6. Figure 9
figure('Color', 'w', 'Position', [100 100 1100 650]);
tiledlayout(2, 1, 'TileSpacing', 'compact');

% (a) The whole summer
nexttile;
h1 = plot(tPK, Tair, 'Color', [0.70 0.70 0.70]); hold on;
h2 = plot(dayList + hours(12), TmaxDay, 'r-', 'LineWidth', 1.5);
h3 = xregion(wkStart, wkEnd + days(1), 'FaceColor', [1 0.75 0.2], 'FaceAlpha', 0.3);
h4 = plot(tPK(iT), Tmax, 'ko', 'MarkerFaceColor', 'y', 'MarkerSize', 8);
yline(52, '--k', 'Jacobabad weather station: 52 °C (PMD, reported 27 May 2024)');
text(tPK(iT) + days(3), Tmax + 1.5, sprintf('ERA5 peak: %.1f °C', Tmax));
grid on;  ylim([10 56]); xlim([datetime(2024,5,1) datetime(2024,9,1)]);
ylabel('Air temperature (°C)');
title('Air temperature at Jacobabad, 1 May to 31 Aug 2024 (Pakistan time)');
legend([h1 h2 h3 h4], {'Every hour', 'Hottest hour of each day', 'Hottest week', ...
       'Hottest hour of the summer'}, 'Location', 'south', 'NumColumns', 4);

% (b) The hottest day, hour by hour
nexttile;
dayHot = dateshift(tPK(iT), 'start', 'day');
k  = (dayOf == dayHot);
hr = hour(tPK(k));                 % 0, 1, 2, ... 23
Td = Tair(k);
Gd = G(k);
yyaxis right
bar(hr - 0.5, Gd, 1, 'FaceAlpha', 0.35, 'EdgeColor', 'none');   % each bar covers the hour it measures
ylabel('Sunlight (W/m^2)');  ylim([0 1100]);
yyaxis left
plot(hr, Td, '-o', 'LineWidth', 2);
ylabel('Air temperature (°C)');  ylim([25 52]);
[jump, ij] = max(diff(Td));
text(hr(ij+1) + 0.3, Td(ij+1) - 1.5, ...
    sprintf('\\leftarrow jump of %.0f °C in one hour (ERA5 data feature)', jump));
grid on;  xlim([0 24]);  xticks(0:3:24);
xlabel('Hour of the day (Pakistan time)');
title(sprintf('Hottest day (%s): the sun peaks around midday, the air peaks in the afternoon', ...
      string(dayHot, 'dd MMM yyyy')));

sgtitle('Step 3B: Jacobabad weather, summer 2024 (ERA5)');