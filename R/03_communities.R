# =============================================================================
# 03_communities.R
# Read the BC Conservation Officer Service (BCCOS) black bear statistics by
# community for 2024 and 2025, and give each community a map location.
#
# Input (not in Git; download from gov.bc.ca into data-raw/):
#   data-raw/2024_black_bear_statistics_by_community.pdf  bears dispatched by BCCOS
#   data-raw/2025_black_bear_statistics_by_community.pdf  bears dispatched and
#                                                         euthanized by BCCOS
# Locations: Canadian Geographical Names Database, Natural Resources Canada
#   (Open Government Licence - Canada), via the GeoNames web service. Replies
#   are saved in data-raw/geonames/ so each name is looked up only once.
#
# Output (not in Git; the source data may not be redistributed):
#   data/community_kills.csv   one row per community and year, with latitude and longitude
#   data/region_kills.csv      one row per COS region and year
#
# Run from the project folder, in Terminal:  Rscript R/03_communities.R
# Needs the pdftools package (install once in the RStudio Console:
# install.packages("pdftools")).
#
# Note on definitions: the 2024 file counts bears "dispatched", which matches
# the 2024 "destroyed by BCCOS" total in the predator statistics (303). The
# 2025 file splits kills into dispatched (public safety) and euthanized
# (welfare). The map compares 2024 with the 2025 total of both.
# =============================================================================

suppressPackageStartupMessages({
  library(pdftools)
  library(dplyr)
  library(purrr)
  library(stringr)
  library(readr)
  library(jsonlite)
})

raw_dir <- "data-raw"
geo_dir <- file.path(raw_dir, "geonames")
out_dir <- "data"
dir.create(geo_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(out_dir, showWarnings = FALSE)

pdf_files <- c(`2024` = file.path(raw_dir, "2024_black_bear_statistics_by_community.pdf"),
               `2025` = file.path(raw_dir, "2025_black_bear_statistics_by_community.pdf"))
stopifnot(all(file.exists(pdf_files)))

regions <- c("Kootenay", "Okanagan", "Omineca", "Peace Liard", "Skeena",
             "South Coast", "Thompson Cariboo", "West Coast")

# ---- Read the PDFs ----------------------------------------------------------

# Each page has a region table on the left and a community table on the right,
# so one line of text can hold two entries. An entry is a name (words separated
# by single spaces) followed by two or more spaces and one number (2024) or
# three numbers: dispatched, euthanized, total (2025).
entry_pattern <- paste0("([A-Za-z0-9][A-Za-z0-9'.&\\-]*(?: [A-Za-z0-9'.&\\-]+)*)",
                        "\\s{2,}(\\d+)(?:\\s+(\\d+)\\s+(\\d+))?(?=\\s|$)")

read_entries <- function(path, year) {
  lines <- pdf_text(path) |> str_split("\n") |> unlist()
  str_match_all(lines, entry_pattern) |>
    map(~ as_tibble(.x, .name_repair = ~ c("match", "name", "n1", "n2", "n3"))) |>
    list_rbind() |>
    mutate(year = as.integer(year),
           across(c(n1, n2, n3), as.integer),
           # 2024 has one number (dispatched); 2025 has three
           dispatched = n1,
           euthanized = if_else(is.na(n3), 0L, n2),
           total      = if_else(is.na(n3), n1, n3)) |>
    select(year, name, dispatched, euthanized, total)
}

entries <- imap(pdf_files, read_entries) |> list_rbind()

region_kills <- entries |> filter(name %in% regions)
totals       <- entries |> filter(name == "Total")
community    <- entries |> filter(!name %in% c(regions, "Total"))

# Checks: one row per region and community each year, and the parts add up to
# the published totals (which also match the monthly predator statistics:
# 303 in 2024 and 211 in 2025)
stopifnot(nrow(region_kills) == 2 * length(regions),
          !any(duplicated(community[, c("year", "name")])),
          nrow(totals) == 4)  # each year has a region total and a community total
check <- totals |>
  group_by(year) |>
  summarise(published = first(total), .groups = "drop") |>
  left_join(region_kills |> group_by(year) |> summarise(regions = sum(total)), by = "year") |>
  left_join(community |> group_by(year) |> summarise(communities = sum(total)), by = "year")
print(check)
stopifnot(all(totals$total == rep(check$published, each = 2)),
          all(check$regions == check$published),
          all(check$communities == check$published))

# ---- Locations ------------------------------------------------------------------

# Names in the PDFs that are spelled differently in the national place names
# database, or that need a more specific name to find the right place
aliases <- c(
  "Brittania Beach"   = "Britannia Beach",
  "Canyon Hotsprings" = "Canyon Hot Springs",
  "Goldbridge"        = "Gold Bridge",
  "Pinatan Lake"      = "Pinantan Lake",
  "Skidegate Reserve" = "Skidegate",
  "Doig"              = "Doig River",
  "Kluskus"           = "Kluskus 1",          # Indian reserve
  "West Kelowna"      = "City of West Kelowna"
)

# Names that match several unrelated places (here, 13 creeks of the same name)
# and no community, so they cannot be placed. They are left off the map and
# counted in a note under it.
unplaceable <- c("Miller Creek")

# Names placed at a nearby feature of the same name because the database has
# no populated place by that name (checked by eye): Jordan River (river mouth,
# beside the community), Ness Lake (lake, beside the community), and Quadra
# Island (island).

# Place types to prefer, in order, when a name matches more than one place:
# cities, towns, villages, other municipalities, unincorporated areas, Indian
# reserves, then anything else (CGNDB "concise" codes)
type_rank <- c("CITY", "TOWN", "VILG", "MUN1", "MUN2", "DIST", "UNP", "IR")

lookup_place <- function(name) {
  if (name %in% unplaceable) return(tibble(name = name))
  query <- if (name %in% names(aliases)) aliases[[name]] else name
  path  <- file.path(geo_dir, paste0(str_replace_all(query, "[^A-Za-z0-9]", "_"), ".json"))
  if (!file.exists(path)) {
    url <- paste0("https://geogratis.gc.ca/services/geoname/en/geonames.json?province=59&q=",
                  URLencode(query, reserved = TRUE))
    download.file(url, path, quiet = TRUE, mode = "wb")
    Sys.sleep(0.2)  # be polite to the server
  }
  items <- fromJSON(path)$items
  if (length(items) == 0 || nrow(items) == 0) return(tibble(name = name))
  hits <- tibble(place = items$name, type = items$concise$code,
                 lat = items$latitude, lon = items$longitude) |>
    filter(str_to_lower(place) == str_to_lower(query))
  if (nrow(hits) == 0) return(tibble(name = name))
  hits |>
    mutate(rank = coalesce(match(type, type_rank), length(type_rank) + 1L),
           n_matches = n()) |>
    arrange(rank) |>
    slice(1) |>
    transmute(name = name, place, type, lat, lon, n_matches)
}

places <- map(sort(unique(community$name)), lookup_place) |> list_rbind()

missing <- filter(places, is.na(lat))
if (any(!missing$name %in% unplaceable)) {
  message("Communities with no location (add them to `aliases`):")
  print(setdiff(missing$name, unplaceable))
}
# Names that matched more than one place, to check by eye
message("Names that matched more than one place (first choice kept):")
print(filter(places, n_matches > 1) |> select(name, type, lat, lon, n_matches), n = Inf)

# Every location must fall inside British Columbia's bounding box
located <- filter(places, !is.na(lat))
stopifnot(all(between(located$lat, 48.2, 60.1)), all(between(located$lon, -139.1, -114.0)))

community_kills <- community |>
  left_join(select(places, name, lat, lon, place_type = type), by = "name") |>
  arrange(year, desc(total), name)

# ---- Save -------------------------------------------------------------------------

write_csv(community_kills, file.path(out_dir, "community_kills.csv"))
write_csv(rename(region_kills, region = name), file.path(out_dir, "region_kills.csv"))
message(sprintf("Saved %d community-years (%d without a location) and %d region-years to %s/",
                nrow(community_kills), sum(is.na(community_kills$lat)), nrow(region_kills), out_dir))
