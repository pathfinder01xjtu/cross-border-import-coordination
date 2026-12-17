function make_caseL(opts)
% Generate CaseL.xlsx: large case on the second interconnector (2 GW), 100 suppliers in 6 groups.
% Parameters of each supplier are drawn uniformly from the group ranges with the fixed seed 20261026.
% Inputs : opts (optional) overrides the tunable settings below, used only for calibration runs;
%          data/sg_demand_20261026.csv (study-day demand shape, EMA), data/weather_raw_*.csv (via case_weather), case_common
% Output : data/CaseL.xlsx
% Usage (from the folder that contains data/):  addpath data; make_caseL
root = fileparts(fileparts(mfilename('fullpath')));
c = case_common();
w = case_weather();
s = c.src;

%% Tunable settings (source type study assumption / derived)
peak_2030 = 9500;          % MW, 2030 base peak (EMA forecast range)
n_ccgt = 20;               % CCGT units drawn (16-20); n_online of them are online
n_online = 15;             % CCGT units online: the n_online units with the lowest heat rate of the n_ccgt drawn
ccgt_size = [600, 600];    % MW per CCGT, drawn uniformly (400-600)
pmin_share = [0.65, 0.65]; % CCGT minimum output share (typical range 40-50 %, raised to 65 %)
ess_hours = 8;             % storage energy / power of the Johor solar-storage group, h
a_sg_slope = 5;            % a_sg = a_sg_slope / Pg_max
rating_scale = 0.7;        % factor on the export-rating ranges of all groups
lf_wind = 0.40;            % load factor of the Vietnamese wind-storage group on the study day
if nargin >= 1 && ~isempty(opts)
    peak_2030 = opts.peak_2030; n_ccgt = opts.n_ccgt; n_online = opts.n_online; ccgt_size = opts.ccgt_size;
    pmin_share = opts.pmin_share; ess_hours = opts.ess_hours; a_sg_slope = opts.a_sg_slope;
    rating_scale = opts.rating_scale; lf_wind = opts.lf_wind;
end
rng(20261026, 'twister');

%% Singapore side: demand scaled to the 2030 peak, units online in 2030
opts = detectImportOptions(fullfile(root, 'data', 'sg_demand_20261026.csv'));
opts = setvartype(opts, 'end_SGT', 'string');       % keep "00:30" as text
ts0 = readtable(fullfile(root, 'data', 'sg_demand_20261026.csv'), opts);
D = ts0.D_sg_MW * peak_2030 / max(ts0.D_sg_MW);
size_c = ccgt_size(1) + (ccgt_size(2) - ccgt_size(1)) * rand(n_ccgt, 1);
pmin_c = pmin_share(1) + (pmin_share(2) - pmin_share(1)) * rand(n_ccgt, 1);
HR_c = sort(6.9 + 0.7 * rand(n_ccgt, 1));                          % GJ/MWh (HHV)
% Keep the n_online units with the lowest heat rate (first n_online after sorting); all n_ccgt are
% drawn so that the random numbers of the suppliers below are unchanged
size_c = size_c(1:n_online); pmin_c = pmin_c(1:n_online); HR_c = HR_c(1:n_online);
Pg_max = [round(size_c); 341; 341];                                % + 2 OCGT of 341 MW
J = numel(Pg_max);                                                 % n_online + 2
Pg_min = [round(pmin_c .* Pg_max(1:n_online)); 0; 0];
Pg_init = [Pg_max(1:n_online) * D(1) / sum(Pg_max(1:n_online)); 0; 0];
Rup = [c.ramp_ccgt * Pg_max(1:n_online); c.ramp_fast * [341; 341]];
HR = [HR_c; 10.5; 10.5];                                            % OCGT heat rate 10.5 GJ/MWh
% Rounding: MW, MW/h and $/MWh to 2 decimals, coefficients below 1 to 2 significant digits;
% Pg_init is computed from the unrounded demand before D is rounded
Pg_init = round(Pg_init, 2); Rup = round(Rup, 2); D = round(D, 2);
a_sg = round(a_sg_slope ./ Pg_max, 2, 'significant');
b_sg = round(HR * (c.fuel_sg + c.carbon_L), 2);
units = table((1:J)', Pg_min, Pg_max, Pg_init, Rup, Rup, a_sg, b_sg, ...
    'VariableNames', {'id', 'Pg_min', 'Pg_max', 'Pg_init', 'Rup_sg', 'Rdn_sg', 'a_sg', 'b_sg'});

%% Suppliers: group, count, export-rating range (MW), zone
groups = ["Johor PV-BESS", "Malaysian PV", "Vietnam offshore wind", "Vietnam offshore wind-BESS", "Lao hydro", "Malaysian gas"];
count  = [20, 25, 20, 10, 15, 10];
lo     = rating_scale * [50, 30, 50, 50, 30, 50];
hi     = rating_scale * [150, 100, 120, 100, 100, 150];
zone   = ["JH", "PM", "VN", "VN", "PM", "PM"];
E_sum  = 0.5 * sum(w.solar_JH);                  % full-load hours of Johor PV on the study day
E_wind = 0.5 * sum(w.wind_VN);                   % full-load hours of Vietnamese offshore wind on the study day
N = sum(count);
tech = strings(N, 1); zn = strings(N, 1);
[P_exp, wind, solar, Pu, Pch, E_max, a_u, b_u, Rup_u, eta, soc_init, soc_min, c_cur, c_ess, scale, n_units] = deal(zeros(N, 1));
i = 0;
for g = 1:numel(groups)
    for k = 1:count(g)
        i = i + 1;
        tech(i) = groups(g); zn(i) = zone(g);
        P_exp(i) = round(lo(g) + (hi(g) - lo(g)) * rand(), 1);
        scale(i) = 0.95 + 0.10 * rand();
        switch g
            case 1      % Johor solar-storage: PV by the 60 % load-factor rule, storage ratio between Linggiu and SJREC
                solar(i) = c.lf_export * P_exp(i) * 24 / E_sum;
                E_max(i) = solar(i) * (5.12 / 4 + (4.3 / 2.2 - 5.12 / 4) * rand());
                Pch(i) = E_max(i) / ess_hours;
            case 2      % LSS-type PV without storage
                solar(i) = P_exp(i) / c.eta_hvdc;
            case 3      % Vietnamese offshore wind
                wind(i) = P_exp(i) / c.eta_hvdc;
            case 4      % wind + storage sized by the load-factor rule, no rand() call
                wind(i) = lf_wind * P_exp(i) * 24 / E_wind;
                Pch(i) = P_exp(i); E_max(i) = 4 * Pch(i);     % 4 h storage at the approved capacity
            case 5      % Lao hydro: energy cost from LTMS-type to Tuas-EDL-type, 2-4 units
                Pu(i) = P_exp(i) / c.eta_hvdc;
                b_u(i) = c.b_ltms_hydro + (c.b_edl_hydro - c.b_ltms_hydro) * rand();
                n_units(i) = randi([2, 4]);
                Rup_u(i) = c.ramp_fast * Pu(i);
            case 6      % Malaysian gas (TNB / IPP): heat rate 7.0-7.8 GJ/MWh, gas price Tier 1-2, 2-3 units
                Pu(i) = P_exp(i) / c.eta_hvdc;
                b_u(i) = (7.0 + 0.8 * rand()) * (c.gas_my_t1 + (c.gas_my_t2 - c.gas_my_t1) * rand());
                n_units(i) = randi([2, 3]);
                Rup_u(i) = c.ramp_ccgt * Pu(i);
        end
    end
end
a_u(Pu > 0) = 1 ./ Pu(Pu > 0);
has_ess = E_max > 0;
eta(:) = 1; eta(has_ess) = c.eta_ch;
soc_init(has_ess) = 0.5; soc_min(has_ess) = 0.1;
c_ess(has_ess) = c.c_ess; c_cur(wind + solar > 0) = c.c_cur;
scale(Pu > 0) = 1;
% Rounding, after all derived quantities are computed from the unrounded values (same random
% numbers in the same order): approved export to 1 MW; MW, MWh, MW/h, $/MWh and profile_scale to
% 2 decimals; a_u and eta_ch to 2 significant digits
P_exp = round(P_exp);
wind = round(wind, 2); solar = round(solar, 2); Pu = round(Pu, 2); Pch = round(Pch, 2); E_max = round(E_max, 2);
b_u = round(b_u, 2); Rup_u = round(Rup_u, 2); c_ess = round(c_ess, 2); scale = round(scale, 2);
a_u = round(a_u, 2, 'significant'); eta = round(eta, 2, 'significant');
sup = table((1:N)', tech, wind, solar, Pu, Pch, E_max, a_u, b_u, Rup_u, eta, soc_init, soc_min, c_cur, c_ess, ...
    zn, scale, n_units, P_exp, ...
    'VariableNames', {'id', 'technology', 'wind_MW', 'solar_MW', 'Pu_max', 'Pch_max', 'E_max', 'a_u', 'b_u', 'Rup_u', ...
    'eta_ch', 'soc_init', 'soc_min', 'c_cur', 'c_ess', 'zone', 'profile_scale', 'n_units', 'P_exp_max'});

%% Time series and hourly weather
ts = table((1:48)', ts0.end_SGT, D, w.solar_JH', w.wind_VN', w.solar_JH', w.solar_PM', w.wind_VN', ...
    'VariableNames', {'interval', 'end_SGT', 'D_sg', 'solar_pu', 'wind_pu', 'solar_pu_JH', 'solar_pu_PM', 'wind_pu_VN'});
hourly = table(w.hour, w.GHI_JH, w.wind_VN_start, w.wind_VN_end, w.GHI_PM, ...
    'VariableNames', {'hour_start_SGT', 'GHI_hour_W_m2', 'VN_wind_start_ms', 'VN_wind_end_ms', 'GHI_PM_hour_W_m2'});

%% Parameters
params = cell2table({
    "dt", 0.5, "time step", "Δt", "h", "public data", "EMA half-hourly trading periods"
    "eta_hvdc", c.eta_hvdc, "corridor efficiency from sending to receiving side", "η", "pu", "study assumption", "fixed-efficiency proxy"
    "tau_res", c.tau_res, "reserve response time", "τ", "h", "study assumption", "10 min, " + s.nems_reserve
    "pi_min", 0, "legacy parameter (unused in case studies)", "πmin", "$/MWh", "legacy / not applied", "Not used by m01_read_data; negative reference offers are permitted (see Supplementary Table S5)"
    "pi_max", round(c.pi_max, 2), "offer price cap", "πmax", "$/MWh", "public data", s.price_cap + ", rounded to 2 decimals"
    "alpha_off", 0.5, "offer weight", "α", "pu", "study assumption", "sensitivity 0 / 0.5 / 1"
    "delta_block", 1, "Stage III pricing block", "δ", "MW", "study assumption", "eq:mcblock"
    "shortfall", 0.15, "renewable contingency shortfall", "ΔRES", "pu", "study assumption", "forecast shortfall stress"
    "P_tie", 2000, "corridor capacity at the sending side", "Ptie", "MW", "official disclosure", s.ic_second
    "delta_sg", 1, "λSG block size", "δSG", "MW", "study assumption", "eq:lamsg"}, ...
    'VariableNames', {'code', 'value', 'meaning', 'symbol', 'unit', 'source_type', 'note'});
params = convertvars(params, {'code', 'meaning', 'symbol', 'unit', 'source_type', 'note'}, 'string');

%% Overview
inst = sup.wind_MW + sup.solar_MW + sup.Pu_max;
overview = table(["Case"; "Study day"; "Corridor"; "Singapore side"; "Singapore units"; "Suppliers"; "Money"; "Weather"; "Runs"; "Generation"], ...
    ["L: second interconnector (2 GW) + 100 suppliers"; "demand shape of 2026-10-26, 48 half-hourly intervals"; ...
     sprintf('second interconnector, sending side P_tie = 2000 MW, η = %g; the existing 1 GW interconnector is treated as exogenous and not modeled', c.eta_hvdc); ...
     sprintf('demand of the study day scaled to the 2030 base peak of %g MW', peak_2030); ...
     sprintf('%d CCGT online (%g–%g MW each, %g MW in total; %d units drawn, the %d with the lowest heat rate online) + OCGT 2 × 341 MW', n_online, min(Pg_max(1:n_online)), max(Pg_max(1:n_online)), sum(Pg_max(1:n_online)), n_ccgt, n_online); ...
     sprintf('%d suppliers in 6 groups; approved export capacity %.0f MW in total (= %.2f times 2 GW); installed generation capacity %.0f MW in total', N, sum(P_exp), sum(P_exp) / 2000, sum(inst)); ...
     "All amounts in US$; S$, RM and THB converted at the ECB rates of the study day"; "three grid points: Johor, central Peninsular Malaysia and southern Vietnam offshore; conversion rules in data/case_weather.m"; ...
     "m06_central('L'); m07_lpgt('L')"; "data/make_caseL.m, random seed 20261026"], ...
    [s.ic_second; s.demand; s.ic_second; s.peak; s.ses_cap + "; " + s.unit_size; s.vn_wind; s.fx; s.openmeteo; ""; ""], ...
    'VariableNames', {'item', 'value_or_description', 'source'});

%% Parameter map
rows = {
    "Singapore side", "D_sg", "Dˢᴳ", sprintf('study-day profile × %g / %.1f, rounded to 2 decimals', peak_2030, max(ts0.D_sg_MW)), "MW", "half-hourly", "derived", s.demand + "; " + s.peak
    "Singapore units", "Pg_max", "Pᴳmax", sprintf('%d CCGT drawn from U[%g, %g], the %d with the lowest heat rate online; OCGT 2 × 341', n_ccgt, ccgt_size, n_online), "MW", "fixed over the day", "derived", "16–20 CCGT of 400–600 MW each; OCGT of 341 MW each; " + s.unit_size + "; " + s.ses_cap
    "Singapore units", "Pg_min", "Pᴳmin", sprintf('CCGT U[%g, %g] × rating; OCGT 0', pmin_share), "MW", "fixed over the day", "study assumption", "CCGT minimum output set to 65% of rating (typical range 40–50%); the OCGT serve as fast reserve with a minimum output of 0 (study assumption)"
    "Singapore units", "Pg_init", "Pᴳ₀", "CCGT: demand of the first interval (before rounding) shared in proportion to capacity, rounded to 2 decimals; OCGT 0", "MW", "initial value", "derived", ""
    "Singapore units", "Rup_sg / Rdn_sg", "Rᴳ", "CCGT 2.5 %/min × rating; OCGT full range in 10 min", "MW/h", "fixed over the day", "technical proxy", "typical CCGT ramp 2–3 %/min"
    "Singapore units", "b_sg", "bᴳ", "heat rate × (fuel price + emission factor × carbon tax); CCGT heat rate U[6.9, 7.6] GJ/MWh, OCGT heat rate 10.5; rounded to 2 decimals", "$/MWh", "fixed over the day", "derived", sprintf('fuel %.3f $/GJ + carbon cost %.3f $/GJ = %.4f tCO2/GJ × %.2f $/t (S$50/t ÷ %.4f); %s; the OCGT heat rate is a technical proxy and also carries the carbon tax', c.fuel_sg, c.carbon_L, c.ef_gas, c.ctax_L, c.fx_sgd, s.hr_std)
    "Singapore units", "—", "", sprintf('fuel price %.3f $/GJ = S$13.4/MMBtu ÷ %.4f ÷ 1.055056', c.fuel_sg, c.fx_sgd), "$/GJ", "fixed over the day", "public data (public summary of a commercial database)", s.lng
    "Singapore units", "—", "", sprintf('emission factor %.4f tCO2/GJ (HHV) = 0.0561 × 0.9', c.ef_gas), "tCO2/GJ", "fixed over the day", "public data", s.ef_gas
    "Singapore units", "—", "", sprintf('carbon tax S$50/t = %.2f $/t (lower end of the 2030 target range S$50–80)', c.ctax_L), "$/t", "fixed over the day", "official disclosure", s.ctax
    "Singapore units", "a_sg", "aᴳ", sprintf('a = %g / Pg_max, 2 significant digits', a_sg_slope), "$/(MW²h)", "fixed over the day", "study assumption", "small positive value"
    "Corridor", "P_tie", "Ptie", "capacity at the sending side 2000", "MW", "fixed over the day", "official disclosure", s.ic_second
    "Corridor", "tau_res", "τ", "10 min", "h", "fixed over the day", "study assumption", s.nems_reserve
    "All suppliers", "P_exp_max", "", sprintf('group ranges × %g; drawn values first kept to 0.1 MW and used to derive the capacities and storage, then rounded to 1 MW in the workbook (the unscaled group ranges total about 4 times 2 GW)', rating_scale), "MW", "fixed over the day", "derived", "group ranges of export capacity"
    "Johor PV-BESS (20)", "P_exp_max", "", "U[50, 150] × rating_scale", "MW", "fixed over the day", "derived", "prototype: " + s.ema_approval
    "Johor PV-BESS (20)", "solar_MW / E_max / Pch_max", "", sprintf('0.6 × P_exp × 24 / %.4f h; E/MWp U[5.12/4, 4.3/2.2]; E / %g h; all rounded to 2 decimals', E_sum, ess_hours), "", "fixed over the day", "derived", s.lf_rule + "; " + s.sembcorp + "; " + s.ditrolic
    "Malaysian PV (25)", "P_exp_max / solar_MW", "", "U[30, 100] × rating_scale; solar = P_exp / η, no storage; solar rounded to 2 decimals", "MW", "fixed over the day", "derived", s.lss
    "Vietnam offshore wind (20)", "P_exp_max / wind_MW", "", "U[50, 120] × rating_scale; wind = P_exp / η, rounded to 2 decimals", "MW", "fixed over the day", "derived", s.vn_wind
    "Vietnam offshore wind-BESS (10)", "P_exp_max / wind_MW / storage", "", sprintf('U[50, 100] × rating_scale; wind = %.2f × P_exp × 24 / %.4f h (load-factor rule); Pch = P_exp, E = 4 Pch (4 h); all derived from the values before rounding, then rounded to 2 decimals', lf_wind, E_wind), "MW", "fixed over the day", "study assumption", "group range of export capacity; the load factor and the storage duration are study assumptions"
    "Lao hydro (15)", "P_exp_max", "", "U[30, 100] × rating_scale; Pu = P_exp / η, rounded to 2 decimals", "MW", "fixed over the day", "derived", s.ltms + "; " + s.tuas_edl
    "Lao hydro (15)", "b_u", "bᵤ", sprintf('U[%.2f, %.2f] (from LTMS type to Tuas-EDL type), rounded to 2 decimals', c.b_ltms_hydro, c.b_edl_hydro), "$/MWh", "fixed over the day", "derived", s.thai_wheel + "; " + s.lao_ppa + "; the Malaysian wheeling charge is scaled by the distance ratio of 0.75 (derived)"
    "Lao hydro (15)", "n_units", "", "randi[2, 4]", "", "fixed over the day", "technical proxy", "2–4 turbines for a hydro plant of the 100 MW class"
    "Malaysian gas (10)", "P_exp_max", "", "U[50, 150] × rating_scale; Pu = P_exp / η, rounded to 2 decimals", "MW", "fixed over the day", "derived", "group range of export capacity"
    "Malaysian gas (10)", "b_u", "bᵤ", sprintf('heat rate U[7.0, 7.8] × gas price U[%.3f, %.3f] $/GJ, rounded to 2 decimals', c.gas_my_t1, c.gas_my_t2), "$/MWh", "fixed over the day", "derived", s.my_gas + "; the heat rate is a technical proxy; " + s.no_ctax_my
    "Malaysian gas (10)", "n_units", "", "randi[2, 3]", "", "fixed over the day", "technical proxy", "2–3 combined-cycle units"
    "All suppliers", "profile_scale", "", "renewable suppliers U[0.95, 1.05], rounded to 2 decimals; dispatchable suppliers 1", "pu", "fixed over the day", "study assumption", "independent ±5% perturbation within a group"
    "Storage", "c_ess / eta_ch / soc", "", sprintf('%.2f $/MWh (rounded to 2 decimals); √0.85 with 2 significant digits = %g; 0.5 / 0.1', round(c.c_ess, 2), round(c.eta_ch, 2, 'significant')), "", "fixed over the day", "derived", s.battery + "; " + s.atb
    "Dispatchable units", "a_u / Rup_u", "", "1 / Pu_max (2 significant digits); hydro 6 × Pu_max, gas 1.5 × Pu_max (MW/h, rounded to 2 decimals); all from Pu_max before rounding", "", "fixed over the day", "study assumption", "m01 converts them per unit"
    "Renewable profiles", "solar_pu_JH / solar_pu_PM / wind_pu_VN", "", "three grid points", "pu", "half-hourly", "public data", s.openmeteo
    "Exchange rates", "—", "", "USD/SGD, USD/MYR, USD/THB", "", "study day", "public data", s.fx
    "Reference", "λSG diagnostic range", "", sprintf('USEP S$100–200/MWh = US$%.1f–%.1f/MWh', 100 / c.fx_sgd, 200 / c.fx_sgd), "$/MWh", "", "public data", s.usep
    "Reference", "—", "", "basis of the spinning reserve", "", "", "official disclosure", s.reserve
    "Reference", "—", "", "existing interconnector (Case S)", "", "", "official disclosure", s.ic_existing};
ref = cell2table(rows, 'VariableNames', {'object', 'MATLAB_name', 'symbol', 'meaning', 'unit', 'time_scale', 'source_type', 'source_bounds_conversion'});
ref = convertvars(ref, ref.Properties.VariableNames, 'string');

write_case_workbook(fullfile(root, 'data', 'CaseL.xlsx'), overview, params, units, sup, ts, hourly, c.fields, ref);
fprintf('CaseL.xlsx written: %d suppliers, export ratings %.0f MW, SG CCGT %g MW, Pmin sum %g MW\n', N, sum(P_exp), ...
    sum(Pg_max(1:n_online)), sum(Pg_min));
end
