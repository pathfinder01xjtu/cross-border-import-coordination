# Supplementary material and case data

This repository holds the supplementary material and the case data of the paper "Decentralized Coordination of Cross-Border Electricity Imports With Capacity-Constrained Shared Corridors" (submitted).

## Files

- `supplementary.pdf`: supplementary material (case data and sources, allocation methods M1–M5, Singapore-side model and computation of the import boundary, additional results).
- `data/CaseS.xlsx`, `data/CaseL.xlsx`: workbooks of the two cases (sheets Overview, Parameters, SG_units, Suppliers, Halfhourly, Hourly_weather, Field_notes, Parameter_map).
- `data/make_caseS.m`, `data/make_caseL.m`: MATLAB scripts that generate the two workbooks.
- `data/case_common.m`: exchange rates, fuel prices, carbon tax, wheeling charges and the source texts used by both scripts.
- `data/case_weather.m`: conversion of the hourly weather data into half-hourly PV and wind availability.
- `data/write_case_workbook.m`: writes one workbook.
- `data/sg_demand_20261026.csv`: measured Singapore system demand on the study day.
- `data/raw/20261026.xls`: the EMA table from which the demand is taken.
- `data/weather_raw_JH.csv`, `data/weather_raw_PM.csv`, `data/weather_raw_VN.csv`: hourly irradiance and 100 m wind speed at the three grid points.
- `data/sources.md`: description of the data files and the rounding rules.

## Cases

- **Case S**: the existing Singapore–Peninsular Malaysia interconnector of about 1 GW, shared by five existing or planned suppliers (Linggiu, SJREC, LTMS Lao hydro, LTMS Malaysian gas, Tuas-EDL).
- **Case L**: a planned second interconnector of 2 GW, shared by 100 synthetic suppliers in six groups (Johor PV-BESS, Malaysian PV, Vietnam offshore wind, Vietnam offshore wind-BESS, Lao hydro, Malaysian gas).

Both cases use the study day 26 October 2026 with 48 half-hourly intervals (Singapore time, UTC+8).

## Units

Power in MW, energy in MWh, costs in US$, prices in $/MWh. Amounts in S$, RM and THB are converted at the ECB reference rates of the study day (1.2806 SGD/USD, 4.0875 MYR/USD, 33.805 THB/USD), as in the supplementary material.

## Offer price floor clarification

The legacy `pi_min = 0` entry in the `Parameters` sheets is **not used** by the numerical model or the case studies. It is retained only for backward compatibility with the published workbook layout. The model intentionally permits negative reference offer prices; Table S5 of the supplementary material reports a minimum of −2.06 US$/MWh in both cases. The data reader explicitly skips `pi_min`; no offer-price floor is imposed by that entry. The market-rule price limits discussed in the paper are distinct from this unused legacy field.

## Regenerating the workbooks

The workbooks were generated with MATLAB R2026b. From the repository root:

```
addpath data; make_caseS; make_caseL
```

Case S is deterministic; Case L draws its supplier parameters with the fixed seed 20261026. The scripts need only the files in `data/`. The workbook texts mention the model functions m01, m06_central and m07_lpgt of the authors' implementation, which is not part of this repository.

## Data sources

Public sources include the Energy Market Authority of Singapore (EMA), Open-Meteo, the ECB, and company and government disclosures. Each parameter and its source are listed in the Overview and Parameter_map sheets of the workbooks and in `data/case_common.m`.
