%% Step 2, Part C: Waste every time the switch flips (switching loss)
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Method: D. Graovac, M. Purschel, A. Kiep, "MOSFET Power Losses Calculation Using the
%   Data-Sheet Parameters", Infineon Application Note (2006). The note says its linear
%   switching model gives the worst case for switching losses. Here: Qgs2 = Qgs/2.
% GaN switch GS66508T (GaN Systems datasheet, Rev 200227): QGS 1.7 nC, QGD 2.2 nC,
%   plateau 3 V, internal RG 1.1 ohm, drive 0 to 6 V, EOSS 8 uJ and QOSS 64 nC at 400 V.
%   Measured: EON 47.5 uJ, EOFF 8 uJ at 400 V, 15 A, RG(on) 10 ohm, RG(off) 1 ohm.
% Silicon switch IPB60R045P7 (Infineon datasheet): Qgs 20 nC, Qgd 28 nC, plateau 5.2 V,
%   internal RG 2 ohm, Eoss 9.4 uJ at 400 V; switching times tested at VGS 13 V, RG 3 ohm.
% Diode (same in both chargers): Wolfspeed C6D20065G SiC Schottky: QC 62 nC and
%   EC 9.5 uJ at 400 V; no reverse recovery charge.

clear; clc; close all;

V = 400;                     % voltage the switch blocks when OFF (V)
I = 5;                       % current the switch carries when it flips (A), from Part 2A

%% 1. Switch data. Each switch is driven the way its maker tested it.
% Fields: Qgs, Qgd (C), plateau (V), internal RG, RG for turn-on and turn-off (ohm),
%         drive voltage (V), Eoss (J)
gan = struct('Qgs',1.7e-9,'Qgd',2.2e-9,'Vpl',3.0,'Rint',1.1,'Ron',10,'Roff',1, ...
    'Vdr',6,'Eoss',8e-6);
si  = struct('Qgs',20e-9,'Qgd',28e-9,'Vpl',5.2,'Rint',2.0,'Ron',3,'Roff',3, ...
    'Vdr',13,'Eoss',9.4e-6);

% Diode charge that the switch must supply at every turn-on (same for both)
Qc = 62e-9;  Ec = 9.5e-6;
E_diode = Qc*V - Ec;         % energy lost in the switch (J)

%% 2. How long each flip takes, and the energy lost while it flips
% Time to move the gate charge with the gate current = charge x resistance / voltage
flipTimes = @(s) deal( (s.Qgs/2 + s.Qgd) * (s.Ron  + s.Rint) / (s.Vdr - s.Vpl), ...  % turn-on
    (s.Qgs/2 + s.Qgd) * (s.Roff + s.Rint) / s.Vpl );              % turn-off

[ton_g, toff_g] = flipTimes(gan);
[ton_s, toff_s] = flipTimes(si);

% During a flip, voltage and current overlap: energy = 1/2 x V x I x time
Eon_g  = 0.5*V*I*ton_g;   Eoff_g = 0.5*V*I*toff_g;
Eon_s  = 0.5*V*I*ton_s;   Eoff_s = 0.5*V*I*toff_s;

Etot_g = Eon_g + Eoff_g + gan.Eoss + E_diode;
Etot_s = Eon_s + Eoff_s + si.Eoss  + E_diode;

%% 3. Check the method against GaN Systems' own measurement (400 V, 15 A)
% Their test circuit (datasheet Fig. 18) is assumed to use a second GaN switch as the
% "diode", so the turn-on also includes that switch's charge: QOSS x V - EOSS.
E_check_on  = 0.5*V*15*ton_g + (64e-9*V - 8e-6);
E_check_off = 0.5*V*15*toff_g;

fprintf('CHECK against GaN Systems measurement (400 V, 15 A):\n');
fprintf('  Turn-on : method %5.1f uJ   measured 47.5 uJ\n', 1e6*E_check_on);
fprintf('  Turn-off: method %5.1f uJ   measured  8.0 uJ\n', 1e6*E_check_off);
fprintf('  Total   : method %5.1f uJ   measured 55.5 uJ\n\n', 1e6*(E_check_on + E_check_off));

%% 4. Our charger (400 V, 5 A): energy lost in ONE flip cycle
fprintf('OUR CHARGER (400 V, 5 A), energy per on-off cycle:\n');
fprintf('                         GaN        Silicon\n');
fprintf('  Turn-on time        %6.1f ns   %6.1f ns\n', 1e9*ton_g,  1e9*ton_s);
fprintf('  Turn-off time       %6.1f ns   %6.1f ns\n', 1e9*toff_g, 1e9*toff_s);
fprintf('  Turn-on overlap     %6.1f uJ   %6.1f uJ\n', 1e6*Eon_g,  1e6*Eon_s);
fprintf('  Turn-off overlap    %6.1f uJ   %6.1f uJ\n', 1e6*Eoff_g, 1e6*Eoff_s);
fprintf('  Own capacitance     %6.1f uJ   %6.1f uJ\n', 1e6*gan.Eoss, 1e6*si.Eoss);
fprintf('  Diode charge        %6.1f uJ   %6.1f uJ\n', 1e6*E_diode, 1e6*E_diode);
fprintf('  TOTAL per cycle     %6.1f uJ   %6.1f uJ\n\n', 1e6*Etot_g, 1e6*Etot_s);
fprintf('Silicon loses %.1f times more energy per cycle than GaN.\n', Etot_s/Etot_g);
fprintf('At 100,000 cycles per second (100 kHz): GaN %.1f W, silicon %.1f W\n', ...
    Etot_g*1e5, Etot_s*1e5);

%% 5. Figure 7: where the switching energy goes
names = categorical({'GaN (GS66508T)', 'Silicon (IPB60R045P7)'});
names = reordercats(names, {'GaN (GS66508T)', 'Silicon (IPB60R045P7)'});
parts = 1e6 * [Eon_g Eoff_g gan.Eoss E_diode;
    Eon_s Eoff_s si.Eoss  E_diode];
figure('Color', 'w');
bar(names, parts, 'stacked');
grid on;
ylabel('Energy lost per on-off cycle (\muJ)');
title('Step 2C: Energy wasted every time the switch flips (400 V, 5 A)');
legend('Turning on', 'Turning off', 'Own capacitance', 'Diode charge', ...
    'Location', 'northwest');