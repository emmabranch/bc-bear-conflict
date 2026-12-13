# Bears, berries, and bins: black bear conflict in British Columbia

[![Monthly build check](https://github.com/emmabranch/bc-bear-conflict/actions/workflows/monthly-check.yml/badge.svg)](https://github.com/emmabranch/bc-bear-conflict/actions/workflows/monthly-check.yml)

Black bear conflict calls and outcomes in British Columbia, 2011 to 2026, and what tracks them. An analysis of BC Conservation Officer Service predator statistics: trends, seasonality, the share of attended calls ending in a bear being killed, and count models testing whether conflict tracks salmon returns, weather, and area burned.

**Live site:** https://emmabranch.github.io/bc-bear-conflict/ · **More projects:** [github.com/emmabranch](https://github.com/emmabranch)

![Walking black bear motif](images/motif.svg)

> This is a personal project. It is not affiliated with or endorsed by the BC Conservation Officer Service.

## What it does

- Reads the BCCOS black bear predator statistics (monthly, April 2011 to the present) from the published DOCX files, kept locally.
- Builds one monthly series, documenting the 2025 change from "destroyed" to "dispatched" and "euthanized".
- Describes trends and seasonality, flags unusually busy or quiet years (observed versus expected, with 95% prediction intervals), and tests whether the season is shifting.
- Calculates outcome rates per 100 attended calls, with a sensitivity analysis for the 2025 definition change.
- Fits negative binomial models of conflict calls against salmon spawners, spring and summer weather, and area burned, with sensitivity analyses.
- Maps bears killed by conservation officers by community and region (2024 and 2025).
- Publishes a Quarto site with interactive charts and a map in the project's colours.

## Data and licences

| Source | Use | Licence or terms |
|---|---|---|
| BC Conservation Officer Service, predator statistics (black bear), gov.bc.ca | Conflict calls and outcomes | General gov.bc.ca copyright terms (not the Open Government Licence). Analysis only: no tables reproduced, no data redistributed, and raw files are not in this repository |
| BC Conservation Officer Service, black bear statistics by community, 2024 and 2025 | Map | As above |
| Pacific Salmon Foundation, cleaned NuSEDS ([doi:10.5281/zenodo.19959144](https://doi.org/10.5281/zenodo.19959144)) | Salmon spawners | CC BY 4.0 |
| Environment and Climate Change Canada, historical daily climate data | Weather | ECCC Data Services End-use Licence (credit: based on Environment and Climate Change Canada data) |
| BC Wildfire Service, fire perimeters (historical), BC Data Catalogue | Area burned | Open Government Licence – British Columbia |
| Natural Resources Canada, Canadian Geographical Names Database | Community locations | Open Government Licence – Canada |

- **Code:** MIT licence (see [`LICENSE`](LICENSE)).
- **Text and charts:** CC BY 4.0, credit Emma Branch. The underlying figures belong to the BC Conservation Officer Service and are not covered by this licence.

## How to reproduce

Requires R (4.3 or later) with dplyr, tidyr, purrr, readr, stringr, xml2, pdftools, jsonlite, MASS, ggplot2, plotly, leaflet, ragg, and systemfonts, and Quarto.

1. Download into `data-raw/` from the [BC Conservation Officer Service predator statistics page](https://www2.gov.bc.ca/gov/content/environment/plants-animals-ecosystems/wildlife/human-wildlife-conflict/predator-statistics-black-bear):
   - `predator_historical_statistics_black_bear.docx` and `predator_statistics_black_bear.docx`
   - `2024_black_bear_statistics_by_community.pdf` and `2025_black_bear_statistics_by_community.pdf`
2. Salmon and wildfire inputs are read from two sibling projects (paths set at the top of `R/02_covariates.R`): the PSF NuSEDS file and yearly area burned. Change the paths if your copies live elsewhere.
3. In Terminal, from the project folder:

   ```bash
   Rscript R/01_read_bccos.R      # BCCOS monthly series and checks
   Rscript R/02_covariates.R      # downloads ECCC weather; builds salmon, weather, and wildfire covariates
   Rscript R/03_communities.R     # community PDFs and place-name locations
   quarto render
   ```

Cleaned files go to `data/` and downloads to `data-raw/`; both are excluded from Git. Decisions about the data are logged in [`notes/decisions.md`](notes/decisions.md).

## Limitations

- The analysis is ecological, not causal, and province-wide totals can hide local effects.
- Call volume reflects who reports and how, not only bear behaviour.
- The outcome definitions changed in 2025, so comparisons across that break need care.
- Only 14 full years are available, so only large associations could be detected.
- Monthly models treat months as independent, so their intervals are likely too narrow.
- Community counts cover two years and are counts, not rates.

## About me

I'm Emma Branch, an epidemiologist and data analyst in British Columbia, and a PhD candidate in Population and Public Health at the University of British Columbia. I've spent about 10 years working with health research data, including registry analytics, REDCap database design, data governance, and performance measurement. I mostly work in R, SAS, and SQL, and build reports and tools with Quarto, Shiny, leaflet, and Power BI. Lately I've been applying the same habits to environmental and ocean data, mostly because I like maps and fish.

[More projects](https://github.com/emmabranch) · [LinkedIn](https://www.linkedin.com/in/embranch/) · emma.branch@gmail.com
