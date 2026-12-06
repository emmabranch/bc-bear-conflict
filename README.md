# Bears, berries, and bins: black bear conflict in British Columbia

Black bear conflict calls and outcomes in British Columbia, 2011 to 2026, and what tracks them. An analysis of BC Conservation Officer Service predator statistics: trends, seasonality, the share of attended calls ending in a bear being killed, and count models testing whether conflict tracks salmon returns, drought, and area burned.

**Live site:** https://emmabranch.github.io/bc-bear-conflict/ · **More projects:** [github.com/emmabranch](https://github.com/emmabranch)

![Walking black bear motif](images/motif.svg)

> This is a personal project. It is not affiliated with or endorsed by the BC Conservation Officer Service. Work in progress.

## What it does

- Reads the BCCOS black bear predator statistics (monthly, April 2011 to the present) from the published DOCX files, kept locally.
- Builds one monthly series, documenting the 2025 change from "destroyed" to "dispatched" and "euthanized".
- Describes trends and seasonality, and the share of attended calls ending in a bear being killed.
- Fits count models (Poisson or negative binomial) of conflict calls and bears killed against salmon returns, drought, and area burned, with sensitivity analyses.
- Publishes a Quarto site with charts in the project's colours and an interactive map.

## Data and licences

| Source | Use | Licence or terms |
|---|---|---|
| BC Conservation Officer Service, predator statistics (black bear), gov.bc.ca | Conflict calls and outcomes | General gov.bc.ca copyright terms (not the Open Government Licence). Analysis only: no tables reproduced, no data redistributed, and raw files are not in this repository |

- **Code:** MIT licence (see [`LICENSE`](LICENSE)).
- **Text and charts:** CC BY 4.0, credit Emma Branch. The underlying figures belong to the BC Conservation Officer Service and are not covered by this licence.

## How to reproduce

Requires R (4.3 or later) and Quarto. Download the black bear predator statistics (DOCX) from gov.bc.ca into `data-raw/`, then run the scripts in `R/` in order and `quarto render`. Details to come.

## Limitations

- The analysis is ecological, not causal.
- Call volume reflects who reports and how, not only bear behaviour.
- The outcome definitions changed in 2025, so comparisons across that break need care.

## About me

I'm Emma Branch, an epidemiologist and data analyst in British Columbia, and a PhD candidate in Population and Public Health at the University of British Columbia. I've spent about 10 years working with health research data, including registry analytics, REDCap database design, data governance, and performance measurement. I mostly work in R, SAS, and SQL, and build reports and tools with Quarto, Shiny, leaflet, and Power BI. Lately I've been applying the same habits to environmental and ocean data, mostly because I like maps and fish.

[More projects](https://github.com/emmabranch) · [LinkedIn](https://www.linkedin.com/in/embranch/) · emma.branch@gmail.com
