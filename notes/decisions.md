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
