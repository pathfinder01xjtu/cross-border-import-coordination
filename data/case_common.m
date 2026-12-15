function c = case_common()
% Constants, conversions and source texts shared by make_caseS.m and make_caseL.m.
% All money in US$. Exchange rates are the ECB reference rates of the study day 2026-10-26.
% Output: c.fx_* exchange rates; c.fuel_sg ($/GJ), c.gas_my_* ($/GJ); c.wheel_th, c.wheel_my ($/MWh);
%         c.c_ess, c.eta_ch, c.eta_hvdc, c.tau_res, ...; c.src.* source texts; c.fields (sheet Field_notes)

%% Exchange rates (ECB via Frankfurter API), units per 1 US$
c.fx_sgd = 1.2806; c.fx_myr = 4.0875; c.fx_thb = 33.805;
GJ_per_MMBtu = 1.055056;

%% Fuel and wheeling
c.fuel_sg = 13.4 / c.fx_sgd / GJ_per_MMBtu;            % Singapore LNG import price, $/GJ (~9.92)
c.ef_gas = 0.0561 * 0.9;                               % natural gas tCO2/GJ (HHV): IPCC 56.1 kg/GJ (LHV) x LHV/HHV 0.9
c.ctax_S = 45 / c.fx_sgd;                              % Singapore carbon tax 2026-2027, S$45/t, in $/t (case S)
c.ctax_L = 50 / c.fx_sgd;                              % 2030: lower end of S$50-80/t, in $/t (case L)
c.carbon_S = c.ef_gas * c.ctax_S;                      % carbon cost per GJ of gas, $/GJ (case S)
c.carbon_L = c.ef_gas * c.ctax_L;                      % (case L)
c.gas_my_t1 = 34.14 / c.fx_myr / GJ_per_MMBtu;         % Malaysian power-sector gas, Tier 1, $/GJ
c.gas_my_t2 = 44.76 / c.fx_myr / GJ_per_MMBtu;         % Tier 2
c.gas_my_avg = 39.45 / c.fx_myr / GJ_per_MMBtu;        % average
c.wheel_th = 35.879;                                   % Thai wheeling LTMS 2.0, $/MWh
c.wheel_my = 0.75 * c.wheel_th;                        % Malaysian wheeling, estimate (distance ratio)
c.hydro_var = 5;                                       % hydro variable cost at the plant, $/MWh
c.ppa_xayaburi = 2160 / c.fx_thb;                      % Lao export hydro PPA, $/MWh (2.16 THB/kWh)
c.ppa_pakbeng = 2712.9 / c.fx_thb;                     % 2.7129 THB/kWh
c.b_ltms_hydro = c.hydro_var + c.wheel_th + c.wheel_my;     % LTMS-type Lao hydro, $/MWh
c.b_edl_hydro = c.ppa_pakbeng + c.wheel_th + c.wheel_my;    % Tuas-EDL-type Lao hydro, $/MWh

%% Technology and model settings
c.eta_hvdc = 0.97;                     % corridor efficiency (research setting)
c.tau_res = 10 / 60;                   % reserve response time, h (NEMS contingency reserve, 10 min)
c.eta_ch = sqrt(0.85);                 % ATB round-trip efficiency 0.85, split symmetrically
c.c_ess = 100e3 / (2 * 6000);          % battery 100 $/kWh over 6000 full cycles, per MWh of charge or discharge
c.c_cur = 2;                           % curtailment cost, $/MWh
c.ramp_ccgt = 0.025 * 60;              % CCGT ramp 2.5 %/min of rating, in rating per hour
c.ramp_fast = 6;                       % hydro / OCGT: full range in 10 min, in rating per hour
c.pmin_ccgt = 0.45;                    % CCGT minimum output, share of rating
c.lf_export = 0.6;                     % export-dedicated PV sized for daily energy 0.6 * rating * 24 h
c.pi_max = 4500 / c.fx_sgd;            % offer cap: market price cap S$4,500/MWh in US$

%% Source texts
s.ema_approval = "EMA media release, 2026-08-07 (conditional approval of Linggiu 300 MW and SJREC 600 MWac) https://www.ema.gov.sg/news-events/news/media-releases/2026/ema-grants-conditional-approvals-900mw-electricity-trade-between-peninsular-malaysia-singapore";
s.sembcorp = "Sembcorp disclosure (Linggiu: about 2.2 GWp PV + up to 4.3 GWh storage) https://www.sembcorp.com/sg/news-and-insights/news/2026/sembcorp-receives-conditional-approval-for-renewable-power-import-project-from-peninsular-malaysia-to-singapore/";
s.ditrolic = "IFC/Ditrolic, 2025-11 (SJREC phase 1: about 4 GWp PV + 5.12 GWh storage)";
s.ic_existing = "EMA, 2022-10-26; The Star, 2024-12-10 (existing Malaysia-Singapore interconnector of about 1 GW, bidirectional; allocations LTMS 200 MW + CBES-RE 300 MW)";
s.ic_second = "TNB/SP/SGEI joint statement on the joint development agreement, 2025-10-17 (second interconnector of up to 2 GW, target 2030)";
s.ltms = "EGAT/TNB/EDL EWA Phase 2, 2026-01-14 (LTMS Lao branch up to 100 MW, wheeled through Thailand and Malaysia)";
s.thai_wheel = "Resolution of Thailand's National Energy Policy Council (reported by Thansettakij): LTMS 2.0 Thai wheeling charge 3.5879 US cents/kWh = 35.879 $/MWh";
s.lao_ppa = "EPPO; Bangkok Post 2023: Lao export hydro PPAs, Xayaburi 2.16 THB/kWh, Pak Beng 2.7129 THB/kWh";
s.tuas_edl = "The Edge, 2026-10-30 (Tuas-EDL Lao hydro MoU: 100 -> 300 -> 500 MW)";
s.lss = "Energy Commission of Malaysia, 2025-11-13 (LSS5 average RM0.170/kWh, LSS5+ RM0.152/kWh)";
s.my_gas = "ST Performance Booklet 2026 (Malaysian power-sector gas: Tier 1 RM34.14, Tier 2 RM44.76, average RM39.45 per MMBtu)";
s.hr_std = "EMA consultation on the heat rate standard (new CCGT heat rate not above 6.920 GJ/MWh, HHV)";
s.unit_size = "EMA RFP 2023-2026 (registered capacity of a new unit capped at 600 MW, any excess must provide its own reserve; single CCGT units of the 600-670 MW class)";
s.ses_cap = "EMA Singapore Energy Statistics, Ch. 2 (installed capacity 13,261 MW in 1H2025; CCGT/cogeneration 10,115 MW (2024); OCGT 1,042 MW) https://www.ema.gov.sg/resources/singapore-energy-statistics";
s.reserve = "EMA Operating Reserve Policy (spinning reserve covers the loss of the largest online unit)";
s.peak = "EMA ESO 2025; EMA RFP 2026 (peak demand 8.2-8.6 GW in 2025; 9.6-11.4 GW after 2031)";
s.usep = "EMA SES, Ch. 5 (USEP mostly S$100-200/MWh in 2025)";
s.battery = "Kenanga Research, 2026-04 (battery about 100 $/kWh in 2026)";
s.vn_wind = "World Bank 2025 (Vietnam offshore wind PDP8 target: 6-17 GW in 2030-2035)";
s.fx = "ECB reference rates of 2026-10-26 (retrieved through the Frankfurter API): USD/SGD 1.2806, USD/MYR 4.0875, USD/THB 33.805 https://api.frankfurter.app/2026-10-26?from=USD&to=SGD,MYR,THB";
s.lng = "Intratec: Natural Gas (LNG) import price, Singapore, about S$13.4/MMBtu in 2026-02 https://www.intratec.us/solutions/energy-prices-markets/commodity/natural-gas-price-singapore";
s.ef_gas = "IPCC 2006 Guidelines, Vol. 2, Ch. 2, default emission factor: natural gas 56.1 kgCO2/GJ (LHV); converted with LHV/HHV of about 0.9 to 0.0505 tCO2/GJ (HHV), as the heat rates are on an HHV basis";
s.ctax = "NEA/NCCS carbon tax: S$25/t in 2024-2025, S$45/t in 2026-2027, target S$50-80/t by 2030; the 2026 budget statement indicated that 2030 may be at the lower end of the range";
s.no_ctax_my = "Malaysia has no carbon tax in force on the power sector, so the Malaysian gas suppliers carry no carbon cost";
s.demand = "EMA weekly table 20261026.xls, System Demand (Actual), cells B6:B53 (SHA256 of the original table 17a6f95c..., stored in data/raw/; values in data/sg_demand_20261026.csv)";
s.atb = "NREL ATB 2025, utility-scale battery storage (round-trip efficiency 0.85) https://atb.nlr.gov/electricity/2025/utility-scale_battery_storage";
s.openmeteo = "Open-Meteo historical API https://open-meteo.com/en/docs/historical-weather-api; raw data in data/weather_raw_*.csv";
s.price_cap = "EMA market price cap of S$4,500/MWh, converted to US$ at the exchange rate of the study day";
s.lf_rule = "EMA import condition: annual load factor of 60%";
s.nems_reserve = "NEMS contingency reserve with a response time of 10 min";
c.src = s;

%% Sheet Field_notes (shared)
code = ["wind_MW"; "solar_MW"; "Pu_max"; "n_units"; "P_exp_max"; "Pch_max"; "E_max"; "a_u"; "b_u"; "Rup_u"; "eta_ch"; ...
    "soc_init"; "soc_min"; "c_cur"; "c_ess"; "zone"; "profile_scale"; ...
    "Pg_min"; "Pg_max"; "Pg_init"; "Rup_sg"; "Rdn_sg"; "a_sg"; "b_sg"; "D_sg"; "solar_pu"; "wind_pu"];
meaning = ["Export-dedicated wind capacity, MW"; "PV AC capacity, MW"; "Total capacity of the dispatchable units, MW (whole plant)"; ...
    "Number of dispatchable units (0 for PV, wind and storage suppliers)"; ...
    "Approved export capacity, MW (receiving side)"; "Storage power (charge and discharge), MW"; "Storage energy capacity, MWh"; ...
    "Quadratic cost of the whole plant, $/(MW^2 h)"; "Linear cost, $/MWh"; ...
    "Ramp limit (up and down) of the whole plant, MW/h"; "One-way charge/discharge efficiency"; "Initial state of charge (share)"; ...
    "Minimum state of charge (share)"; "Curtailment cost, $/MWh"; "Storage throughput cost, $/MWh"; ...
    "Zone of the renewable profiles: JH Johor / PM central Peninsular Malaysia / VN southern Vietnam offshore (not used by dispatchable units)"; ...
    "Output scaling within a group"; ...
    "Minimum output, MW"; "Maximum output, MW"; "Initial output, MW"; "Ramp-up limit, MW/h"; "Ramp-down limit, MW/h"; ...
    "Quadratic cost, $/(MW^2 h)"; "Linear cost, $/MWh"; ...
    "System demand, MW (interval average)"; "Default PV availability (Johor)"; "Default wind availability (Vietnam offshore)"];
scale = [repmat("fixed over the day", 17, 1); repmat("fixed over the day", 7, 1); repmat("half-hourly", 3, 1)];
note = ["m01: Pres_fc = profile_scale x (wind_MW x wind profile + solar_MW x PV profile)"; ""; ...
    "m01 splits the plant into n_units units: each Pu_max/n, a_u*n, b_u, Rup_u/n; the cost curve and ramp capability of the plant are unchanged"; ...
    "The contingency is the outage of one unit: firm = (n-1)/n x Pu_max (subject to the other constraints)"; "0 <= p <= P_exp_max"; ...
    "Pdis_max = Pch_max"; "E_min = soc_min x E_max, E_0 = soc_init x E_max"; "m01 converts to a_u*n per unit"; ""; ...
    "m01 converts to Rup_u/n per unit; Rdn = Rup"; "1 for suppliers without storage"; ""; ""; ""; ""; "m01 selects the profiles by zone"; ...
    "All 1 in Case S; U[0.95, 1.05] within a group in Case L"; ""; ""; ""; ""; ""; ""; ""; ""; "Case L also has solar_pu_JH, solar_pu_PM"; "Case L also has wind_pu_VN"];
srctype = repmat("see Parameter_map", numel(code), 1);
c.fields = table(code, meaning, scale, srctype, note, 'VariableNames', {'code', 'meaning_and_unit', 'time_scale', 'source_type', 'basis'});
end
