function make_caseS(opts, file)
% Generate CaseS.xlsx: small case on the existing Malaysia-Singapore interconnector, 5 suppliers.
% Deterministic, no random numbers.
% Inputs : opts (optional) overrides the tunable settings below, used only for calibration runs;
%          file (optional) output file, default data/CaseS.xlsx
%          data/sg_demand_20261026.csv (study-day demand, EMA), data/weather_raw_*.csv (via case_weather), case_common
% Output : the workbook
% Usage (from the folder that contains data/):  addpath data; make_caseS
root = fileparts(fileparts(mfilename('fullpath')));
c = case_common();
w = case_weather();
s = c.src;

%% Tunable settings (source type study assumption / derived)
tie_margin = 100;          % MW deducted from the 1000 MW interconnector for mutual support (0-200)
ess_hours = 8;             % storage energy / power of the solar-storage suppliers, h
a_sg_slope = 5;            % a_sg = a_sg_slope / Pg_max, i.e. 2 a Pg_max = 2 a_sg_slope $/MWh
if nargin >= 1 && ~isempty(opts)
    tie_margin = opts.tie_margin; ess_hours = opts.ess_hours; a_sg_slope = opts.a_sg_slope;
end
if nargin < 2, file = fullfile(root, 'data', 'CaseS.xlsx'); end

%% Singapore side: study-day demand and the units online on the study day (2026)
opts = detectImportOptions(fullfile(root, 'data', 'sg_demand_20261026.csv'));
opts = setvartype(opts, 'end_SGT', 'string');       % keep "00:30" as text
ts0 = readtable(fullfile(root, 'data', 'sg_demand_20261026.csv'), opts);
D = ts0.D_sg_MW;
% Units online (same rule as Case L): the 15 CCGT with the lowest heat rate of the
% 20-unit fleet (600 x 8, 450 x 6, 370 x 6; heat rate linspace(6.9, 7.6, 20), newest first) plus 2 OCGT of 341 MW
Pg_ccgt = [600 * ones(8, 1); 450 * ones(6, 1); 370 * ones(6, 1)];
HR_ccgt = linspace(6.9, 7.6, numel(Pg_ccgt))';                     % GJ/MWh (HHV)
n_online = 15;
Pg_max = [Pg_ccgt(1:n_online); 341; 341];                          % 7870 + 682 = 8552 MW
J = numel(Pg_max);
HR = [HR_ccgt(1:n_online); 10.5; 10.5];                            % OCGT heat rate 10.5 GJ/MWh
% Rounding: MW, MW/h and $/MWh to 2 decimals, coefficients below 1 to 2 significant digits
Pg_min = round([c.pmin_ccgt * Pg_max(1:n_online); 0; 0], 2);
Pg_init = round([Pg_max(1:n_online) * D(1) / sum(Pg_max(1:n_online)); 0; 0], 2);
Rup_sg = round([c.ramp_ccgt * Pg_max(1:n_online); c.ramp_fast * [341; 341]], 2);
a_sg = round(a_sg_slope ./ Pg_max, 2, 'significant');
b_sg = round(HR * (c.fuel_sg + c.carbon_S), 2);
units = table((1:J)', Pg_min, Pg_max, Pg_init, Rup_sg, Rup_sg, a_sg, b_sg, ...
    'VariableNames', {'id', 'Pg_min', 'Pg_max', 'Pg_init', 'Rup_sg', 'Rdn_sg', 'a_sg', 'b_sg'});

%% Suppliers
E_sum = 0.5 * sum(w.solar_JH);                       % PV full-load hours on the study day (h)
tech = ["Johor PV-BESS"; "Johor PV-BESS"; "Lao hydro"; "Malaysian gas"; "Lao hydro"];
P_exp = [300; 600; 100; 100; 300];
solar = [c.lf_export * 300 * 24 / E_sum; c.lf_export * 600 * 24 / E_sum; 0; 0; 0];
E_max = [solar(1) * 4.3 / 2.2; solar(2) * 5.12 / 4; 0; 0; 0];
Pch = E_max / ess_hours;
Pu = [0; 0; 100; 100; 300] / c.eta_hvdc;
n_units = [0; 0; 3; 2; 4];
% Supplier 3 (LTMS Laos): plant-side variable cost 15 $/MWh instead of c.hydro_var = 5;
% c.hydro_var is kept for the LTMS-type floor of Case L
b_u = [0; 0; c.b_ltms_hydro + 10; 7.4 * c.gas_my_avg; c.b_edl_hydro];
a_u = zeros(5, 1); a_u(Pu > 0) = 1 ./ Pu(Pu > 0);    % 2 a_u Pu_max = 2 $/MWh over the plant range
Rup = [0; 0; c.ramp_fast * Pu(3); c.ramp_ccgt * Pu(4); c.ramp_fast * Pu(5)];
has_ess = E_max > 0;
eta = ones(5, 1); eta(has_ess) = c.eta_ch;
soc_init = 0.5 * has_ess; soc_min = 0.1 * has_ess;
c_ess = c.c_ess * has_ess; c_cur = c.c_cur * (solar > 0);
% Rounding, after all derived quantities are computed from the unrounded values:
% approved export to 1 MW; MW, MWh, MW/h and $/MWh to 2 decimals; a_u and eta_ch to 2 significant digits
P_exp = round(P_exp);
solar = round(solar, 2); E_max = round(E_max, 2); Pch = round(Pch, 2); Pu = round(Pu, 2);
b_u = round(b_u, 2); Rup = round(Rup, 2); c_ess = round(c_ess, 2);
a_u = round(a_u, 2, 'significant'); eta = round(eta, 2, 'significant');
sup = table((1:5)', tech, zeros(5, 1), solar, Pu, Pch, E_max, a_u, b_u, Rup, eta, soc_init, soc_min, c_cur, c_ess, ...
    repmat("JH", 5, 1), ones(5, 1), n_units, P_exp, ...
    'VariableNames', {'id', 'technology', 'wind_MW', 'solar_MW', 'Pu_max', 'Pch_max', 'E_max', 'a_u', 'b_u', 'Rup_u', ...
    'eta_ch', 'soc_init', 'soc_min', 'c_cur', 'c_ess', 'zone', 'profile_scale', 'n_units', 'P_exp_max'});

%% Time series and hourly weather
ts = table((1:48)', ts0.end_SGT, D, w.solar_JH', w.wind_VN', ...
    'VariableNames', {'interval', 'end_SGT', 'D_sg', 'solar_pu', 'wind_pu'});
hourly = table(w.hour, w.GHI_JH, w.wind_VN_start, w.wind_VN_end, ...
    'VariableNames', {'hour_start_SGT', 'GHI_hour_W_m2', 'VN_wind_start_ms', 'VN_wind_end_ms'});

%% Parameters
P_tie = 1000 - tie_margin;
params = param_table({
    "dt", 0.5, "time step", "Δt", "h", "public data", "EMA half-hourly trading periods"
    "eta_hvdc", c.eta_hvdc, "corridor efficiency from sending to receiving side", "η", "pu", "study assumption", "fixed-efficiency proxy"
    "tau_res", c.tau_res, "reserve response time", "τ", "h", "study assumption", "10 min, " + s.nems_reserve
    "pi_min", 0, "legacy parameter (unused in case studies)", "πmin", "$/MWh", "legacy / not applied", "Not used by m01_read_data; negative reference offers are permitted (see Supplementary Table S5)"
    "pi_max", round(c.pi_max, 2), "offer price cap", "πmax", "$/MWh", "public data", s.price_cap + ", rounded to 2 decimals"
    "alpha_off", 0.5, "offer weight", "α", "pu", "study assumption", "sensitivity 0 / 0.5 / 1"
    "delta_block", 1, "Stage III pricing block", "δ", "MW", "study assumption", "eq:mcblock"
    "shortfall", 0.15, "renewable contingency shortfall", "ΔRES", "pu", "study assumption", "forecast shortfall stress"
    "P_tie", P_tie, "corridor capacity at the sending side", "Ptie", "MW", "derived", sprintf('existing interconnector of 1000 MW (official disclosure: %s) less a mutual-support margin of %g MW between the two countries (study assumption)', s.ic_existing, tie_margin)
    "delta_sg", 1, "λSG block size", "δSG", "MW", "study assumption", "eq:lamsg"});

%% Overview
overview = table(["Case"; "Study day"; "Corridor"; "Suppliers"; "Singapore units"; "Money"; "Weather"; "Runs"; "Generation"], ...
    ["S: five users sharing the existing Malaysia-Singapore interconnector"; "2026-10-26, Singapore time UTC+8, 48 half-hourly intervals"; ...
     sprintf('existing interconnector, sending side P_tie = %g MW (1000 MW less a mutual-support margin of %g MW), η = %g', P_tie, tie_margin, c.eta_hvdc); ...
     "1 Linggiu (Sembcorp) PV-BESS 300 MW; 2 SJREC (SSA/Ditrolic) PV-BESS 600 MWac; 3 LTMS Lao branch (EDL) hydro 100 MW; 4 LTMS Malaysian branch (TNB→Keppel) gas 100 MW; 5 Tuas-EDL Lao hydro 300 MW (MoU, medium term)"; ...
     sprintf('15 CCGT online (the 15 units with the lowest heat rate of a 20-unit fleet, 370–600 MW each, %g MW in total) + OCGT 2 × 341 MW, %g MW in total = %.2f times the peak demand (same rule as Case L)', sum(Pg_max(1:n_online)), sum(Pg_max), sum(Pg_max) / max(D)); ...
     "All amounts in US$; S$, RM and THB converted at the ECB rates of the study day"; "PV at the Johor grid point; conversion rules in data/case_weather.m"; ...
     "m06_central('S'); m07_lpgt('S')"; "data/make_caseS.m (deterministic, no random numbers)"], ...
    [s.ema_approval; s.demand; s.ic_existing; s.ltms + "; " + s.tuas_edl; s.ses_cap + "; " + s.unit_size; s.fx; s.openmeteo; ""; ""], ...
    'VariableNames', {'item', 'value_or_description', 'source'});

%% Parameter map
rows = {
    "Singapore side", "D_sg", "Dˢᴳ", "System demand", "MW", "half-hourly", "official disclosure", s.demand
    "Singapore units", "Pg_max", "Pᴳmax", "The 15 CCGT units with the lowest heat rate of the fleet 600×8, 450×6, 370×6 are online (600×8, 450×6, 370×1 = 7870 MW); OCGT 2 × 341; 8552 MW in total", "MW", "fixed over the day", "derived", "Case S and Case L both have 15 CCGT + 2 OCGT online, selected by the same rule; reconstructed fleet with units of 300–600 MW, " + s.unit_size + "; " + s.ses_cap
    "Singapore units", "Pg_min", "Pᴳmin", "CCGT minimum output = 45% of rating; OCGT 0", "MW", "fixed over the day", "technical proxy", "typical CCGT minimum output 40–50%; the OCGT serve as fast reserve with a minimum output of 0 (study assumption, as in Case L)"
    "Singapore units", "Pg_init", "Pᴳ₀", "CCGT initial output = Pg_max × D_1 / ΣPg_max(CCGT), rounded to 2 decimals; OCGT 0", "MW", "initial value", "derived", "demand of the first interval shared in proportion to capacity"
    "Singapore units", "Rup_sg / Rdn_sg", "Rᴳ", "CCGT ramp = 2.5 %/min × rating; OCGT full range in 10 min", "MW/h", "fixed over the day", "technical proxy", "typical CCGT ramp 2–3 %/min"
    "Singapore units", "b_sg", "bᴳ", "heat rate × (fuel price + emission factor × carbon tax); the CCGT heat rates are the first 15 values of a linear spread over 6.9–7.6 GJ/MWh (20 units), OCGT heat rate 10.5; rounded to 2 decimals", "$/MWh", "fixed over the day", "derived", sprintf('fuel %.3f $/GJ + carbon cost %.3f $/GJ = %.4f tCO2/GJ × %.2f $/t (S$45/t ÷ %.4f); %s; the OCGT heat rate is a technical proxy and also carries the carbon tax; %s', c.fuel_sg, c.carbon_S, c.ef_gas, c.ctax_S, c.fx_sgd, s.hr_std, s.fx)
    "Singapore units", "—", "", sprintf('fuel price %.3f $/GJ = S$13.4/MMBtu ÷ %.4f ÷ 1.055056', c.fuel_sg, c.fx_sgd), "$/GJ", "fixed over the day", "public data (public summary of a commercial database)", s.lng
    "Singapore units", "—", "", sprintf('emission factor %.4f tCO2/GJ (HHV) = 0.0561 × 0.9', c.ef_gas), "tCO2/GJ", "fixed over the day", "public data", s.ef_gas
    "Singapore units", "—", "", sprintf('carbon tax S$45/t = %.2f $/t (rate for 2026–2027)', c.ctax_S), "$/t", "fixed over the day", "official disclosure", s.ctax
    "Singapore units", "a_sg", "aᴳ", sprintf('a = %g / Pg_max, 2 significant digits', a_sg_slope), "$/(MW²h)", "fixed over the day", "study assumption", "small positive value so that λSG varies with the demand"
    "Corridor", "P_tie", "Ptie", "capacity at the sending side", "MW", "fixed over the day", "derived", sprintf('1000 MW (%s) − mutual-support margin %g MW (study assumption, 0–200 MW)', s.ic_existing, tie_margin)
    "Corridor", "eta_hvdc", "η", "efficiency from sending to receiving side", "pu", "fixed over the day", "study assumption", "fixed-efficiency proxy"
    "Supplier 1", "P_exp_max", "", "Linggiu approved export 300 MW", "MW", "fixed over the day", "official disclosure", s.ema_approval
    "Supplier 1", "solar_MW", "", sprintf('%.2f MWac = 0.6 × 300 × 24 / %.4f h, rounded to 2 decimals', solar(1), E_sum), "MW", "fixed over the day", "derived", s.lf_rule + "; back-calculated with the Johor irradiance of the study day"
    "Supplier 1", "E_max", "", "solar_MW × 4.3 / 2.2 (solar_MW before rounding), rounded to 2 decimals", "MWh", "fixed over the day", "derived", s.sembcorp
    "Supplier 2", "P_exp_max", "", "SJREC approved export 600 MWac", "MW", "fixed over the day", "official disclosure", s.ema_approval
    "Supplier 2", "solar_MW", "", sprintf('%.2f MWac = 0.6 × 600 × 24 / %.4f h, rounded to 2 decimals', solar(2), E_sum), "MW", "fixed over the day", "derived", s.lf_rule
    "Supplier 2", "E_max", "", "solar_MW × 5.12 / 4 (solar_MW before rounding), rounded to 2 decimals", "MWh", "fixed over the day", "derived", s.ditrolic
    "Suppliers 1–2", "Pch_max", "", sprintf('E_max / %g h (E_max before rounding), rounded to 2 decimals', ess_hours), "MW", "fixed over the day", "study assumption", "storage duration"
    "Suppliers 1–2", "c_ess", "cᴱˢˢ", sprintf('%.2f $/MWh = 100 $/kWh ÷ (2 × 6000 cycles), rounded to 2 decimals', c_ess(1)), "$/MWh", "fixed over the day", "derived", s.battery + "; the cycle life of 6000 cycles is a study assumption"
    "Suppliers 1–2", "c_cur", "cᶜᵘʳ", "curtailment cost 2", "$/MWh", "fixed over the day", "study assumption", ""
    "Suppliers 1–2", "eta_ch", "ηch", sprintf('√0.85, 2 significant digits = %g', eta(1)), "pu", "fixed over the day", "technical proxy", s.atb
    "Suppliers 1–2", "soc_init / soc_min", "", "0.5 / 0.1", "pu", "fixed over the day", "study assumption", ""
    "Supplier 3", "P_exp_max", "", "LTMS Lao branch 100 MW", "MW", "fixed over the day", "official disclosure", s.ltms
    "Supplier 3", "b_u", "bᵤ", sprintf('%.2f = hydro variable cost %g + Thai wheeling %.3f + Malaysian wheeling %.2f', c.b_ltms_hydro + 10, c.hydro_var + 10, c.wheel_th, c.wheel_my), "$/MWh", "fixed over the day", "derived", s.thai_wheel + "; the hydro variable cost of 15 $/MWh is a study assumption; the Malaysian wheeling charge is scaled from the Thai charge by the distance ratio of about 0.75 (derived)"
    "Supplier 3", "n_units", "", "3 units", "", "fixed over the day", "technical proxy", "2–4 turbines for a hydro plant of the 100 MW class"
    "Supplier 4", "P_exp_max", "", "LTMS Malaysian branch 100 MW", "MW", "fixed over the day", "official disclosure", s.ic_existing
    "Supplier 4", "b_u", "bᵤ", sprintf('%.2f = heat rate 7.4 GJ/MWh × %.3f $/GJ', 7.4 * c.gas_my_avg, c.gas_my_avg), "$/MWh", "fixed over the day", "derived", s.my_gas + " (average price); the heat rate of 7.4 is a technical proxy; " + s.no_ctax_my + "; " + s.fx
    "Supplier 4", "n_units", "", "2 units", "", "fixed over the day", "technical proxy", "2–3 combined-cycle units for gas"
    "Supplier 5", "P_exp_max", "", "Tuas-EDL 300 MW (MoU, medium term)", "MW", "fixed over the day", "official disclosure", s.tuas_edl
    "Supplier 5", "b_u", "bᵤ", sprintf('%.2f = Pak Beng PPA %.2f + Thai wheeling %.3f + Malaysian wheeling %.2f', c.b_edl_hydro, c.ppa_pakbeng, c.wheel_th, c.wheel_my), "$/MWh", "fixed over the day", "derived", s.lao_ppa + "; " + s.thai_wheel
    "Supplier 5", "n_units", "", "4 units", "", "fixed over the day", "technical proxy", "3–6 turbines for a hydro plant of the 300 MW class"
    "Suppliers 3–5", "Pu_max", "Pᵤmax", "P_exp_max / η, rounded to 2 decimals", "MW", "fixed over the day", "derived", "the sending-side capacity exactly supports the approved export (before rounding)"
    "Suppliers 3–5", "a_u", "aᵤ", "1 / Pu_max (whole plant, Pu_max before rounding), 2 significant digits; m01 converts it per unit", "$/(MW²h)", "fixed over the day", "study assumption", "small positive value"
    "Suppliers 3, 5", "Rup_u", "Rᵤ", "6 × Pu_max (full range in 10 min), rounded to 2 decimals", "MW/h", "fixed over the day", "technical proxy", "fast hydro regulation"
    "Supplier 4", "Rup_u", "Rᵤ", "1.5 × Pu_max (2.5 %/min), rounded to 2 decimals", "MW/h", "fixed over the day", "technical proxy", "typical CCGT ramp"
    "Renewable profiles", "solar_pu", "", "PV availability at the Johor grid point", "pu", "half-hourly", "public data", s.openmeteo
    "Exchange rates", "—", "", "USD/SGD, USD/MYR, USD/THB", "", "study day", "public data", s.fx
    "Reference", "λSG diagnostic range", "", sprintf('USEP S$100–200/MWh = US$%.1f–%.1f/MWh', 100 / c.fx_sgd, 200 / c.fx_sgd), "$/MWh", "", "public data", s.usep
    "Reference", "—", "", "Singapore peak demand forecast", "MW", "", "public data", s.peak
    "Reference", "—", "", "basis of the spinning reserve", "", "", "official disclosure", s.reserve
    "Reference", "—", "", "Malaysian large-scale solar tariffs (reference for the PV group of Case L)", "", "", "public data", s.lss
    "Reference", "—", "", "second interconnector (Case L)", "", "", "official disclosure", s.ic_second
    "Reference", "—", "", "Vietnam offshore wind (Case L)", "", "", "public data", s.vn_wind};
ref = cell2table(rows, 'VariableNames', {'object', 'MATLAB_name', 'symbol', 'meaning', 'unit', 'time_scale', 'source_type', 'source_bounds_conversion'});
ref = convertvars(ref, ref.Properties.VariableNames, 'string');

write_case_workbook(file, overview, params, units, sup, ts, hourly, c.fields, ref);
fprintf('%s written: P_tie = %g MW, SG units %g MW, solar %s MWac, E %s MWh\n', file, P_tie, sum(Pg_max), ...
    mat2str(solar(1:2)', 6), mat2str(E_max(1:2)', 6));
end

function t = param_table(rows)
% Sheet Parameters from a cell array {code, value, meaning, symbol, unit, source type, note}
t = cell2table(rows, 'VariableNames', {'code', 'value', 'meaning', 'symbol', 'unit', 'source_type', 'note'});
t = convertvars(t, {'code', 'meaning', 'symbol', 'unit', 'source_type', 'note'}, 'string');
end
