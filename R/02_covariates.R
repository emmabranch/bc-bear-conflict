# =============================================================================
# 02_covariates.R
# Build the yearly and monthly covariates used on the Explanations page:
# salmon spawner abundance, weather, and wildfire area burned. These test the
# explanations the province gives for busy bear years (poor natural food from
# low salmon returns or drought, and wildfire). The comparisons are ecological
# (province-wide totals by year or month), not causal.
#
# Inputs:
#   1. Weather: Environment and Climate Change Canada (ECCC) daily climate data,
#      downloaded by this script into data-raw/eccc/ (not in Git). Licence:
#      ECCC Data Services End-use Licence; acknowledge as "based on Environment
#      and Climate Change Canada data". The same products are listed on
#      open.canada.ca under the Open Government Licence - Canada.
#   2. Salmon: Pacific Salmon Foundation cleaned NuSEDS file (CC BY 4.0,
#      doi:10.5281/zenodo.19959144), already downloaded for the BC Salmon
#      Explorer project. Set `salmon_file` below if it lives elsewhere.
#   3. Wildfire: yearly area burned from the bc-wildfire-bigquery project
#      (results/annual.csv), built from BC Wildfire Service fire perimeters and
#      incident locations (Open Government Licence - British Columbia).
#
# Outputs (not in Git, to keep data/ consistent; all inputs can be re-downloaded):
#   data/covariates_yearly.csv    one row per year
#   data/covariates_monthly.csv   one row per month (weather only)
#   data/eccc_stations.csv        the weather stations used, with completeness
#
# Run from the project folder, in Terminal:  Rscript R/02_covariates.R
# The first run downloads about 150 small files from ECCC (a few minutes).
# Files already in data-raw/eccc/ are reused; the current and previous year are
# always downloaded again so the latest months are picked up.
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(purrr)
  library(readr)
  library(stringr)
})

out_dir <- "data"
eccc_dir <- file.path("data-raw", "eccc")
dir.create(out_dir, showWarnings = FALSE)
dir.create(eccc_dir, showWarnings = FALSE, recursive = TRUE)

salmon_file   <- "../bc-salmon-explorer/data-raw/2_nuseds_cuid_streamid_2026-02-20.csv"
wildfire_file <- "../bc-wildfire-bigquery/results/annual.csv"
stopifnot("Salmon file not found; see salmon_file"     = file.exists(salmon_file),
          "Wildfire file not found; see wildfire_file" = file.exists(wildfire_file))

# Study window: the bear series runs April 2011 to July 2026
first_year <- 2011
last_year  <- as.integer(format(Sys.Date(), "%Y"))

# =============================================================================
# 1. Weather
# =============================================================================

# One long-record station in each broad part of the province, roughly one per
# Conservation Officer Service region. Chosen for daily records running from
# 2011 to 2026 with few gaps (checked December 2026). ECCC station IDs.
stations <- tribble(
  ~station_id, ~area,
          155, "Vancouver Island",   # Comox A
          706, "Lower Mainland",     # Agassiz RCS
        42203, "Thompson",           # Kamloops Aut
        48369, "Okanagan",           # Kelowna
         1106, "Kootenay",           # Castlegar BCHPA Dam
        48108, "Cariboo",            # Quesnel Airport Auto
        48248, "Omineca",            # Prince George Airport Auto
        48628, "Skeena",             # Smithers
         1400, "Peace"               # Chetwynd A
)

# Download one station-year of daily data from the ECCC bulk data service
eccc_url <- function(id, year) {
  sprintf(paste0("https://climate.weather.gc.ca/climate_data/bulk_data_e.html?",
                 "format=csv&stationID=%d&Year=%d&Month=1&Day=1&timeframe=2"), id, year)
}
download_station_year <- function(id, year) {
  path <- file.path(eccc_dir, sprintf("%d_%d.csv", id, year))
  refresh <- year >= last_year - 1
  if (!file.exists(path) || file.size(path) == 0 || refresh) {
    download.file(eccc_url(id, year), path, quiet = TRUE, mode = "wb")
    Sys.sleep(0.2)  # be polite to the server
  }
  path
}

files <- expand_grid(station_id = stations$station_id, year = first_year:last_year) |>
  mutate(path = map2_chr(station_id, year, download_station_year))

read_station_year <- function(path, station_id) {
  # The degree sign in "Mean Temp (°C)" is dropped from the column names, so
  # the script works whatever the system's text encoding
  read_csv(path, show_col_types = FALSE, col_types = cols(.default = "c"),
           locale = locale(encoding = "UTF-8"),
           name_repair = ~ iconv(.x, "UTF-8", "ASCII", sub = "")) |>
    transmute(station_id   = station_id,
              station_name = `Station Name`,
              date         = as.Date(`Date/Time`),
              temp_mean    = as.numeric(`Mean Temp (C)`),
              precip       = as.numeric(`Total Precip (mm)`))
}

daily <- pmap(list(files$path, files$station_id), read_station_year) |>
  list_rbind() |>
  filter(date >= as.Date(sprintf("%d-01-01", first_year)), date < Sys.Date())

# Number of days in a month: the 28th plus 4 days falls early in the next
# month, and stepping back by that day of the month gives the last day.
days_in_month <- function(year, month) {
  d <- as.Date(sprintf("%d-%02d-28", year, month)) + 4
  as.integer(format(d - as.integer(format(d, "%d")), "%d"))
}

# Monthly values per station. A month counts only if enough days were reported:
# at least 80% of days for mean temperature, and at least 90% for precipitation
# (a total is more sensitive to missing days than a mean). Months that fail are
# left missing, not filled in.
station_monthly <- daily |>
  mutate(year = as.integer(format(date, "%Y")), month = as.integer(format(date, "%m"))) |>
  group_by(station_id, station_name, year, month) |>
  summarise(days        = n(),
            temp_days   = sum(!is.na(temp_mean)),
            precip_days = sum(!is.na(precip)),
            temp_mean   = mean(temp_mean, na.rm = TRUE),
            precip      = sum(precip, na.rm = TRUE),
            .groups = "drop") |>
  mutate(days_in_mon = days_in_month(year, month),
         temp_mean = if_else(temp_days   >= 0.8 * days_in_mon, temp_mean, NA_real_),
         precip    = if_else(precip_days >= 0.9 * days_in_mon, precip,    NA_real_))

# Anomalies against each station's own average for that calendar month over the
# full years of the study (2012 to 2025). This is a study-period baseline, not
# an official 30-year climate normal. Temperature is a difference in degrees;
# precipitation is a percentage of the station's average for that month.
baseline_years <- 2012:2025
baseline <- station_monthly |>
  filter(year %in% baseline_years) |>
  group_by(station_id, month) |>
  summarise(temp_base = mean(temp_mean, na.rm = TRUE),
            precip_base = mean(precip, na.rm = TRUE), .groups = "drop")

station_monthly <- station_monthly |>
  left_join(baseline, by = c("station_id", "month")) |>
  mutate(temp_anom  = temp_mean - temp_base,
         precip_pct = 100 * precip / precip_base)

# Province-wide index: the average anomaly across stations with a valid value
# that month. Months with fewer than 5 of the 9 stations (a majority) are left
# missing. June 2018 has exactly 5 for both measures.
min_stations <- 5
weather_monthly <- station_monthly |>
  group_by(year, month) |>
  summarise(n_temp     = sum(!is.na(temp_anom)),
            n_precip   = sum(!is.na(precip_pct)),
            temp_anom  = if_else(n_temp   >= min_stations, mean(temp_anom,  na.rm = TRUE), NA_real_),
            precip_pct = if_else(n_precip >= min_stations, mean(precip_pct, na.rm = TRUE), NA_real_),
            .groups = "drop") |>
  mutate(date = as.Date(sprintf("%d-%02d-01", year, month)), .before = 1) |>
  arrange(date)

# Seasonal summaries by year: spring (April and May), when berry plants flower,
# and summer (June to August), when drought can cut the berry crop. Each is the
# mean of the monthly province-wide values, and only if every month is present.
season_summary <- function(months, label) {
  weather_monthly |>
    filter(month %in% months) |>
    group_by(year) |>
    summarise(temp   = if (sum(!is.na(temp_anom))  == length(months)) mean(temp_anom)  else NA_real_,
              precip = if (sum(!is.na(precip_pct)) == length(months)) mean(precip_pct) else NA_real_,
              .groups = "drop") |>
    rename_with(~ paste0(.x, "_", label), c(temp, precip))
}
weather_yearly <- season_summary(4:5, "spring") |>
  full_join(season_summary(6:8, "summer"), by = "year") |>
  rename(temp_anom_spring = temp_spring, precip_pct_spring = precip_spring,
         temp_anom_summer = temp_summer, precip_pct_summer = precip_summer)

# Station list with the share of study months that passed the completeness rules
station_info <- station_monthly |>
  filter(as.Date(sprintf("%d-%02d-01", year, month)) >= as.Date("2011-04-01"),
         as.Date(sprintf("%d-%02d-01", year, month)) <  as.Date(format(Sys.Date(), "%Y-%m-01"))) |>
  group_by(station_id, station_name) |>
  summarise(months = n(),
            pct_months_temp   = round(100 * mean(!is.na(temp_anom))),
            pct_months_precip = round(100 * mean(!is.na(precip_pct))), .groups = "drop") |>
  right_join(stations, by = "station_id") |>
  relocate(area, .after = station_name)

# =============================================================================
# 2. Salmon spawners
# =============================================================================

# NuSEDS counts depend on which streams were surveyed, and survey effort has
# fallen over time. To compare years fairly, use only populations (POP_ID by
# species) with a spawner estimate in every year from 2010 to the last year
# with good coverage. Abundance is MAX_ESTIMATE (the PSF "spawner estimate").
salmon_years <- 2010:2024
salmon <- read_csv(salmon_file, show_col_types = FALSE,
                   col_select = c(SPECIES, POP_ID, region, Year, MAX_ESTIMATE)) |>
  filter(Year %in% salmon_years, !is.na(MAX_ESTIMATE), MAX_ESTIMATE > 0) |>
  # A few populations have more than one row in a year; keep the largest
  group_by(SPECIES, POP_ID, region, Year) |>
  summarise(spawners = max(MAX_ESTIMATE), .groups = "drop")

consistent <- salmon |>
  count(SPECIES, POP_ID) |>
  filter(n == length(salmon_years))

salmon_consistent <- semi_join(salmon, consistent, by = c("SPECIES", "POP_ID"))

# Two versions:
#   salmon_total: total spawners in the consistently surveyed populations. Big
#     runs (Fraser sockeye, pink salmon) dominate, which reflects the amount of
#     fish available to bears.
#   salmon_index: geometric mean, across populations, of each population's
#     spawners relative to its own 2010 to 2024 geometric mean (1 = an average
#     year). Every population counts equally, so a few large runs cannot drive
#     it. Used as a sensitivity analysis.
salmon_yearly <- salmon_consistent |>
  group_by(SPECIES, POP_ID) |>
  mutate(rel = spawners / exp(mean(log(spawners)))) |>
  group_by(year = as.integer(Year)) |>
  summarise(salmon_pops   = n(),
            salmon_total  = sum(spawners),
            salmon_index  = exp(mean(log(rel))),
            .groups = "drop")

# =============================================================================
# 3. Wildfire
# =============================================================================

wildfire_yearly <- read_csv(wildfire_file, show_col_types = FALSE) |>
  transmute(year = as.integer(fire_year), fires = n_fires, area_burned_ha) |>
  filter(year >= first_year)

# =============================================================================
# 4. Combine and save
# =============================================================================

covariates_yearly <- tibble(year = first_year:last_year) |>
  left_join(salmon_yearly,   by = "year") |>
  left_join(wildfire_yearly, by = "year") |>
  left_join(weather_yearly,  by = "year")

# Checks: one row per year and month, and complete covariates for the full
# years used in the models (salmon to 2024, wildfire and weather to 2025)
stopifnot(!any(duplicated(covariates_yearly$year)),
          !any(duplicated(weather_monthly$date)),
          !anyNA(filter(covariates_yearly, year %in% 2012:2024)$salmon_total),
          !anyNA(filter(covariates_yearly, year %in% 2012:2025)$area_burned_ha),
          !anyNA(filter(covariates_yearly, year %in% 2012:2025) |>
                   select(starts_with("temp_anom"), starts_with("precip_pct"))))

write_csv(covariates_yearly, file.path(out_dir, "covariates_yearly.csv"))
write_csv(select(weather_monthly, date, year, month, temp_anom, precip_pct, n_temp, n_precip),
          file.path(out_dir, "covariates_monthly.csv"))
write_csv(station_info, file.path(out_dir, "eccc_stations.csv"))

message(sprintf("Salmon: %d populations surveyed every year, %d to %d",
                nrow(consistent), min(salmon_years), max(salmon_years)))
message("Weather stations (share of months usable, temperature / precipitation):")
walk(seq_len(nrow(station_info)), ~ message(sprintf("  %-28s %-17s %3d%% / %3d%%",
     station_info$station_name[.x], station_info$area[.x],
     station_info$pct_months_temp[.x], station_info$pct_months_precip[.x])))
message(sprintf("Saved covariates for %d to %d to %s/", first_year, last_year, out_dir))
