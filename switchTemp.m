function [Tj, Ploss, nRounds] = switchTemp(s, Tbox, Iin, Irms, on, f, Rth)
% switchTemp  Settled switch temperature for every hour (Steps 3 and 4)
% Project: How heat affects a GaN switch
% Author:  Mohammad Huzaifa Ahmed Khan
%
% Inputs
%   s     : switch data (R25, alpha, Eov, Efix; optional alphaHot)
%   Tbox  : air temperature inside the box for every hour (C)
%   Iin   : switch current for every hour (A)
%   Irms  : effective switch current for every hour (A)
%   on    : true when the charger is switching (there is sun)
%   f     : switching speed (Hz)
%   Rth   : total thermal resistance from the switch to the box air (C/W)
%
% Optional (Step 4): if s has a field alphaHot, the resistance grows with
%   that exponent above 150 C (for example, Prof. Li's measured growth).
%   Without alphaHot, the switch keeps its own growth (Step 3 results unchanged).
%
% The loop: temperature -> resistance -> waste -> new temperature -> ...
% It stops when no hour changes by more than 0.01 C.

T0   = 25 + 273.15;
T150 = 150 + 273.15;
Tj = Tbox;                                   % first guess: switch = box air
for nRounds = 1:50
    R = s.R25 * ((Tj + 273.15) / T0).^s.alpha;                   % Step 1: resistance at Tj
    if isfield(s, 'alphaHot')                                     % Step 4: growth above 150 C
        R150   = s.R25 * (T150 / T0)^s.alpha;
        hot    = (Tj > 150);
        R(hot) = R150 * ((Tj(hot) + 273.15) / T150).^s.alphaHot;
    end
    Ploss = Irms.^2 .* R + on .* f .* (s.Eov * Iin/5 + s.Efix);  % Step 2: waste
    TjNew = Tbox + Ploss * Rth;                                  % new switch temperature
    if max(abs(TjNew - Tj)) < 0.01
        Tj = TjNew;
        return;
    end
    Tj = TjNew;
end
warning('switchTemp: the loop did not settle in 50 rounds');
end
