# Decisions log

Every data and analysis decision, with the numbers behind it. Newest at the bottom.

## Data source files (downloaded 5 December 2026)

- `predator_historical_statistics_black_bear.docx`: yearly totals 2012 to 2024 and monthly tables April 2011 to December 2024. January to March 2011 are shown as "-" (no data).
- `predator_statistics_black_bear.docx` (last updated August 17, 2026): monthly tables January 2025 to July 2026.
- `2024_black_bear_statistics_by_community.pdf` and `2025_black_bear_statistics_by_community.pdf`: black bears killed by BCCOS (not by others), by COS region and community. Not yet used.

## Reading the tables (R/01_read_bccos.R)

- The May table in the historical file is headed "Destroyed by COS" where the others say "Destroyed by BCCOS". Treated as the same column.
- The 2025 change from "destroyed" to "dispatched" and "euthanized" is kept in the original columns, and a combined `killed_*` count (destroyed, or dispatched plus euthanized) is added for comparisons across the break. Whether the historical "destroyed" count included welfare kills is not stated (verify).
- Monthly rows are compared with the published yearly totals. Differences found:
  - 2022: the yearly table's BCCOS and other counts (479 and 92) add up to 571, not its own total of 588. The monthly rows are internally consistent and give 493 by BCCOS and 95 by others (total 588). Calls attended differ by 3 and hazed by 1.
  - 2025: cubs to rehab sum to 33 by month and 38 in the yearly total.
- Decision: the monthly rows are used throughout. Yearly figures on the site are sums of the monthly rows, and the 2022 and 2025 differences are noted on the Methods page.
- Result: 184 months, April 2011 to July 2026, no gaps and no missing counts.

## Outcomes page (outcomes.qmd)

- The tables do not link bears to calls, so outcomes are rates per 100 attended calls, not shares of calls. Only bears killed, moved, or hazed by BCCOS are counted, because bears killed by other entities do not follow from BCCOS attendance. 95% confidence intervals are exact Poisson intervals.
- 2012 to 2024: 18.2 to 26.8 bears killed per 100 attended calls. 2025: 18.9 (dispatched and euthanized together), 15.9 (dispatched only).
- Sensitivity analysis for the definition change, 2025 compared with 2012 to 2024 pooled: rate ratio 0.84 (95% CI 0.74 to 0.97) counting dispatched and euthanized together, and 0.71 (0.61 to 0.83) counting dispatched only. These Wald intervals ignore year-to-year variation; 2025 is close to the lowest earlier years (2012 and 2020), so no claim of a shift is made from one year.
- Hazing fell from 5.8 per 100 attended calls (2012 to 2021 average) to 1.7 (2022 to 2025). Reason not stated in the tables (verify).
- Calls attended per 100 received: 8.9 (2023), 7.2 (2024), 8.2 (2025), compared with 9.2 to 14.3 in 2012 to 2022.

## Covariates for the Explanations page (R/02_covariates.R, 2026-12-06)

- Licences checked 2026-12-06: BC Wildfire Service perimeters and incidents, Open Government Licence – British Columbia; ECCC daily climate data, ECCC Data Services End-use Licence (free use with attribution, "based on Environment and Climate Change Canada data"), also listed on open.canada.ca under the Open Government Licence – Canada; PSF cleaned NuSEDS, CC BY 4.0.
- Weather: 9 ECCC stations, roughly one per COS region (Comox A, Agassiz RCS, Kamloops Aut, Kelowna, Castlegar BCHPA Dam, Quesnel Airport Auto, Prince George Airport Auto, Smithers, Chetwynd A). A station-month counts if at least 80% of days have mean temperature and 90% have precipitation. Anomalies are against each station's 2012 to 2025 mean for that calendar month (study-period baseline, not a 30-year normal). Province value = mean of stations with data, needing at least 5 of 9 (June 2018 has exactly 5).
- Seasons: spring = April and May; summer = June to August.
- Salmon: 311 populations (POP_ID by species) with a spawner estimate (MAX_ESTIMATE) in every year 2010 to 2024, because survey effort fell over time. Main measure = total spawners in those populations; sensitivity = equal-weight geometric mean index. Salmon data end in 2024.
- Wildfire: yearly area burned from bc-wildfire-bigquery/results/annual.csv, to 2025.

## Map page (R/03_communities.R, map.qmd, 2026-12-06)

- Community PDFs read with pdftools. Totals check: 303 (2024) and 211 (2025), matching the region tables and the monthly predator statistics.
- 8 BCCOS regions in the PDFs: Kootenay, Okanagan, Omineca, Peace Liard, Skeena, South Coast, Thompson Cariboo, West Coast. No open boundary file found, so the map shows communities as points and regions as a bar chart.
- Locations: Canadian Geographical Names Database (NRCan, Open Government Licence – Canada), preferring cities, towns, villages, municipalities, unincorporated places, then reserves. Spelling aliases in the script. Jordan River, Ness Lake, and Quadra Island are placed at the river, lake, and island of the same name. Miller Creek (2024, 1 bear) matches 13 creeks and no community, so it is left off the map and noted.
- Em agreed 2026-12-06 that per-community circles with popups fit the analysis-only approach (no table, no download).

## Extra analyses (2026-12-06, Em asked for all three)

- Unusually busy years (Trends): leave-one-year-out NB model (trend + month), 5,000-simulation 95% prediction intervals for yearly totals. Outside interval: 2022 (+23%) and 2023 (+37%) busier; 2018 (-23%) and 2025 (-43%) quieter. 2026 Jan to Jul 7% below expected, within interval. Intervals treat months as independent (likely too narrow).
- Season timing (Trends): 10%, 50%, 90% points from interpolated cumulative monthly counts. Halfway point earlier by 21 days per decade (95% CI -41.3 to +0.2); start -5 (-11.4 to +1.7); end +1 (-5.4 to +6.4).
- 2026 so far (Outcomes): Jan to Jul 2026 vs Jan to Jul 2025, BCCOS kills per 100 attended: 15.3 vs 18.7, RR 0.82 (0.63 to 1.07); dispatched only 0.81 (0.61 to 1.08).
