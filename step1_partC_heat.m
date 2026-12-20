%% Step 1, Part C: Make it hot - how resistance grows with temperature
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Measured resistance from 25 to 400 C: M. Kumar et al. (X. Li group),
%   Appl. Phys. Lett. 126, 213505 (2025), Table I.
% Commercial GaN switch: GaN Systems GS66508T datasheet (Rev 200227):
%   RDS(on) 50 mOhm typical at 25 C and 129 mOhm typical at 150 C.
% Starting electron speed (1500 cm^2/Vs at 25 C) and the 2 contacts (1 ohm*mm each): Part B.

clear; clc; close all;

%% 1. Prof. Li's measurements (Paper 1, Table I)
T_C      = [25 100 200 300 400];     % temperature (C)
Ron_prop = [10 15 25 31 42];         % NiOx device ("proposed sample"), ohm*mm
Ron_ctrl = [12 16 23 33 45];         % device without NiOx ("control sample"), ohm*mm
Rc       = 1;                        % each contact (ohm*mm), kept constant (simplification)

T_K = T_C + 273.15;                  % absolute temperature (Kelvin)
T0  = T_K(1);                        % 25 C = 298.15 K

%% 2. Fit: the "road" resistance grows as (T/T0)^alpha
% Road = total resistance minus the two contacts
road = Ron_prop - 2*Rc;              % 8, 13, 23, 29, 40 ohm*mm

% Taking the log turns the curve into a straight line through zero:
%   log(road/road_25) = alpha * log(T/T0)
X = log(T_K / T0);
Y = log(road / road(1));
alpha = sum(X.*Y) / sum(X.^2);       % best straight line (least squares)

Ron_model = @(TC) 2*Rc + road(1) * ((TC + 273.15) / T0).^alpha;

% Number of electrons stays the same, so the road gets slower electrons:
mu25     = 1500;                                      % from Part B (cm^2/Vs)
mu_model = @(TC) mu25 * ((TC + 273.15) / T0).^(-alpha);

%% 3. Commercial GaN switch (GS66508T): two datasheet points
R_gan = [50 129];                    % mOhm, typical
T_gan = [25 150];                    % C
alpha_gan = log(R_gan(2)/R_gan(1)) / log((T_gan(2)+273.15)/(T_gan(1)+273.15));
Rgan_model = @(TC) R_gan(1) * ((TC + 273.15) / T0).^alpha_gan;

%% 4. Print the results
fprintf('Prof. Li''s NiOx switch (Paper 1):\n');
fprintf('  Fitted heat exponent alpha = %.2f\n\n', alpha);
fprintf('  Temp (C)   Measured   Model   Difference   Electron speed (model)\n');
for i = 1:numel(T_C)
    Rm = Ron_model(T_C(i));
    fprintf('  %5d     %5.0f     %5.1f     %+4.0f %%        %5.0f cm^2/Vs\n', ...
        T_C(i), Ron_prop(i), Rm, 100*(Rm - Ron_prop(i))/Ron_prop(i), mu_model(T_C(i)));
end

fprintf('\nCommercial GaN switch (GS66508T datasheet):\n');
fprintf('  Fitted heat exponent alpha = %.2f\n\n', alpha_gan);

fprintf('How many times higher than at 25 C, at 150 C:\n');
fprintf('  Prof. Li''s switch (model)  = %.2f times\n', Ron_model(150)/Ron_model(25));
fprintf('  Commercial GaN (datasheet) = %.2f times\n', R_gan(2)/R_gan(1));

%% 5. Figure 4: resistance against temperature (Prof. Li's switch)
Tline = linspace(25, 400, 200);
figure('Color', 'w');
plot(T_C, Ron_prop, 'o', 'MarkerSize', 9, 'MarkerFaceColor', [0.85 0.33 0.10]); hold on;
plot(T_C, Ron_ctrl, 's', 'MarkerSize', 8, 'MarkerFaceColor', [0.65 0.65 0.65]);
plot(Tline, Ron_model(Tline), 'LineWidth', 2);
grid on;
xlabel('Temperature (°C)');
ylabel('On-resistance (\Omega\cdotmm)');
title('Step 1C: Prof. Li''s switch gets more resistive when hot');
legend('Measured, NiOx switch (Paper 1)', 'Measured, without NiOx (Paper 1)', ...
    sprintf('Our model: road grows as (T/T_0)^{%.2f}', alpha), ...
    'Location', 'northwest');

%% 6. Figure 5: how many times higher than at 25 C
figure('Color', 'w');
plot(Tline, Ron_model(Tline) / Ron_model(25), 'LineWidth', 2); hold on;
plot(T_C, Ron_prop / Ron_prop(1), 'o', 'MarkerSize', 9, 'MarkerFaceColor', [0.85 0.33 0.10]);
Tg = linspace(25, 150, 100);
plot(Tg, Rgan_model(Tg) / R_gan(1), '--', 'LineWidth', 2);
plot(T_gan, R_gan / R_gan(1), 'd', 'MarkerSize', 9, 'MarkerFaceColor', [0.47 0.67 0.19]);
grid on;
xlabel('Temperature (°C)');
ylabel('Resistance compared with 25 °C (times)');
title('Step 1C: How fast resistance grows with heat');
legend('Prof. Li''s switch (our model)', 'Prof. Li''s switch (measured)', ...
    'Commercial GaN GS66508T (fit)', 'GS66508T datasheet points', ...
    'Location', 'northwest');