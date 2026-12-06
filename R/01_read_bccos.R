# =============================================================================
# 01_read_bccos.R
# Read the BC Conservation Officer Service (BCCOS) black bear predator
# statistics from the published DOCX files and build one monthly series.
#
# Input (not in Git; download from gov.bc.ca into data-raw/):
#   data-raw/predator_historical_statistics_black_bear.docx  April 2011 to December 2024
#   data-raw/predator_statistics_black_bear.docx             January 2025 to the latest month
#
# Output (not in Git; the source data may not be redistributed):
#   data/bccos_black_bear_monthly.csv   one row per month
#   data/bccos_checks.csv               monthly sums compared with published yearly totals
#
# Run from the project folder, in Terminal:  Rscript R/01_read_bccos.R
#
# Definition change in 2025: until December 2024 the tables report bears
# "destroyed". From January 2025 they report bears "dispatched" (killed for
# public safety) and "euthanized" (killed for welfare reasons, such as a bear
# critically injured by a vehicle). The historical definition does not say
# whether welfare kills were included (verify). This script keeps the original
# columns and adds a combined "killed" count (destroyed, or dispatched plus
# euthanized) for comparisons across the break, flagged by `definition_period`.
# =============================================================================

suppressPackageStartupMessages({
  library(xml2)
  library(dplyr)
  library(tidyr)
  library(purrr)
  library(stringr)
  library(readr)
})

raw_dir <- "data-raw"
out_dir <- "data"
dir.create(out_dir, showWarnings = FALSE)

file_hist <- file.path(raw_dir, "predator_historical_statistics_black_bear.docx")
file_curr <- file.path(raw_dir, "predator_statistics_black_bear.docx")
stopifnot(file.exists(file_hist), file.exists(file_curr))

# ---- Helpers ----------------------------------------------------------------

# Read every table in a DOCX, labelled with the text of the paragraph just
# before it (the BCCOS files put a month name or year above each table).
# A DOCX is a zip file; the text lives in word/document.xml.
read_docx_tables <- function(path) {
  tmp <- tempfile()
  unzip(path, files = "word/document.xml", exdir = tmp)
  doc <- read_xml(file.path(tmp, "word", "document.xml"))
  ns  <- xml_ns(doc)
  body_children <- xml_children(xml_find_first(doc, ".//w:body", ns))

  cell_text <- function(node) str_squish(paste(xml_text(xml_find_all(node, ".//w:t", ns)), collapse = ""))

  tables <- list()
  last_label <- NA_character_
  for (node in body_children) {
    tag <- xml_name(node)
    if (tag == "p") {
      txt <- cell_text(node)
      if (nzchar(txt)) last_label <- txt
    } else if (tag == "tbl") {
      rows <- xml_find_all(node, "./w:tr", ns)
      cells <- map(rows, ~ map_chr(xml_find_all(.x, "./w:tc", ns), cell_text))
      tables[[length(tables) + 1]] <- list(label = last_label, cells = cells)
    }
  }
  # Last-updated line, if present (current file only)
  paras <- map_chr(xml_find_all(doc, ".//w:p", ns), cell_text)
  attr(tables, "last_updated") <- str_subset(paras, "^Last updated")[1]
  tables
}

# Standard column names, so both files line up
clean_names <- function(x) {
  x <- str_to_lower(x) |> str_replace_all("[^a-z]", "")
  recode(x,
    "calendaryear"      = "year",
    "year"              = "year",
    "month"             = "month",
    "callsreceived"     = "calls_received",
    "callsattended"     = "calls_attended",
    "destroyedbybccos"  = "destroyed_bccos",
    "destroyedbycos"    = "destroyed_bccos",   # the May table says "COS"
    "destroyedbyother"  = "destroyed_other",
    "destroyedtotal"    = "destroyed_total",
    "dispatchedbybccos" = "dispatched_bccos",
    "dispatchedbyother" = "dispatched_other",
    "euthanizedbybccos" = "euthanized_bccos",
    "euthanizedbyother" = "euthanized_other",
    "total"             = "dispatched_euthanized_total",
    "translocated"      = "translocated",
    "hazed"             = "hazed",
    "cubstorehab"       = "cubs_to_rehab"
  )
}

# Turn one table into a data frame of numbers. "-" (no data, Jan to Mar 2011)
# and blank cells (months not yet reported) become NA.
table_to_df <- function(tab) {
  header <- clean_names(tab$cells[[1]])
  body <- tab$cells[-1]
  df <- as_tibble(do.call(rbind, body), .name_repair = "minimal")
  names(df) <- header
  df |>
    mutate(across(-any_of(c("month", "year")), ~ suppressWarnings(as.numeric(str_remove_all(.x, ",")))))
}

month_names <- month.name

# ---- Read both files ----------------------------------------------------------

tabs_hist <- read_docx_tables(file_hist)
tabs_curr <- read_docx_tables(file_curr)
last_updated <- attr(tabs_curr, "last_updated")
message("Current file: ", last_updated)

# Monthly tables: those whose label is a month name. Each has one row per year.
monthly_from <- function(tabs) {
  tabs |>
    keep(~ .x$label %in% month_names) |>
    map(~ table_to_df(.x) |> mutate(month = match(.x$label, month_names), .before = 1)) |>
    bind_rows() |>
    mutate(year = as.integer(year))
}

monthly_hist <- monthly_from(tabs_hist) |> mutate(source_file = basename(file_hist))
monthly_curr <- monthly_from(tabs_curr) |> mutate(source_file = basename(file_curr))

# ---- Build one monthly series -------------------------------------------------

monthly <- bind_rows(monthly_hist, monthly_curr) |>
  # Drop months with no data at all: Jan to Mar 2011 ("-") and months after the
  # latest report (blank)
  filter(!is.na(calls_received)) |>
  mutate(
    date = as.Date(sprintf("%d-%02d-01", year, month)),
    definition_period = if_else(year <= 2024, "destroyed (to 2024)", "dispatched and euthanized (from 2025)"),
    # Combined lethal outcomes, comparable in name across the break (see header)
    killed_bccos = if_else(year <= 2024, destroyed_bccos, dispatched_bccos + euthanized_bccos),
    killed_other = if_else(year <= 2024, destroyed_other, dispatched_other + euthanized_other),
    killed_total = if_else(year <= 2024, destroyed_total, dispatched_euthanized_total)
  ) |>
  arrange(date) |>
  select(date, year, month, definition_period,
         calls_received, calls_attended,
         killed_bccos, killed_other, killed_total,
         destroyed_bccos, destroyed_other, destroyed_total,
         dispatched_bccos, dispatched_other, euthanized_bccos, euthanized_other,
         dispatched_euthanized_total,
         translocated, hazed, cubs_to_rehab, source_file)

# One row per month, no gaps, and no missing counts (a missing count usually
# means a column header was not recognized by clean_names())
stopifnot(!any(duplicated(monthly$date)))
stopifnot(!anyNA(monthly[, c("calls_received", "calls_attended", "killed_bccos",
                             "killed_other", "killed_total", "translocated",
                             "hazed", "cubs_to_rehab")]))
all_months <- seq(min(monthly$date), max(monthly$date), by = "month")
stopifnot(identical(length(all_months), nrow(monthly)))

# ---- Checks against the published yearly totals --------------------------------

count_cols <- c("calls_received", "calls_attended", "killed_bccos", "killed_other",
                "killed_total", "translocated", "hazed", "cubs_to_rehab")

# Published yearly totals: the historical "Yearly Summary" table (2012 to 2024),
# and the "Total" rows of the current file's yearly tables (2025, and 2026 so far)
yearly_hist <- tabs_hist |>
  keep(~ identical(.x$label, "Yearly Summary")) |>
  pluck(1) |>
  table_to_df() |>
  transmute(year = as.integer(year), calls_received, calls_attended,
            killed_bccos = destroyed_bccos, killed_other = destroyed_other,
            killed_total = destroyed_total, translocated, hazed, cubs_to_rehab)

yearly_curr <- tabs_curr |>
  keep(~ str_detect(.x$label, "^\\d{4}$")) |>
  map(~ table_to_df(.x) |>
        filter(month == "Total") |>
        transmute(year = as.integer(.env$.x$label), calls_received, calls_attended,
                  killed_bccos = dispatched_bccos + euthanized_bccos,
                  killed_other = dispatched_other + euthanized_other,
                  killed_total = dispatched_euthanized_total, translocated, hazed, cubs_to_rehab)) |>
  bind_rows()

yearly_published <- bind_rows(yearly_hist, yearly_curr) |>
  pivot_longer(-year, names_to = "measure", values_to = "published")

checks <- monthly |>
  group_by(year) |>
  summarise(across(all_of(count_cols), sum), months = n(), .groups = "drop") |>
  pivot_longer(all_of(count_cols), names_to = "measure", values_to = "monthly_sum") |>
  inner_join(yearly_published, by = c("year", "measure")) |>
  mutate(difference = monthly_sum - published)

mismatches <- filter(checks, is.na(difference) | difference != 0)
if (nrow(mismatches) == 0) {
  message("All monthly sums match the published yearly totals.")
} else {
  message("Monthly sums that differ from the published yearly totals:")
  print(mismatches, n = Inf)
}

# Known differences, as of the files downloaded in December 2026 (see notes/decisions.md):
#   2022: the yearly table's BCCOS and other counts (479 + 92 = 571) do not add up to
#         its own total (588). The monthly rows are internally consistent and sum to
#         493 + 95 = 588, so the monthly rows are used. Calls attended (+3) and
#         hazed (+1) also differ slightly.
#   2025: cubs to rehab sum to 33 by month but 38 in the yearly total.
# The analysis uses the monthly rows throughout.

# Yearly-table check: BCCOS plus other should equal the total
yearly_internal <- yearly_hist |> filter(killed_bccos + killed_other != killed_total)
if (nrow(yearly_internal) > 0) {
  message("Years where the published yearly table's BCCOS plus other does not equal its total:")
  print(select(yearly_internal, year, killed_bccos, killed_other, killed_total), n = Inf)
}

# Within-month check: BCCOS plus other should equal the total
internal <- monthly |> filter(killed_bccos + killed_other != killed_total)
if (nrow(internal) > 0) {
  message("Months where killed by BCCOS plus by others does not equal the total:")
  print(select(internal, date, killed_bccos, killed_other, killed_total), n = Inf)
}

# ---- Save ---------------------------------------------------------------------

write_csv(monthly, file.path(out_dir, "bccos_black_bear_monthly.csv"))
write_csv(checks, file.path(out_dir, "bccos_checks.csv"))

message(sprintf("Saved %d months, %s to %s, to %s/",
                nrow(monthly), format(min(monthly$date), "%B %Y"),
                format(max(monthly$date), "%B %Y"), out_dir))
