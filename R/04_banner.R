# =============================================================================
# 04_banner.R
# Make the home page hero background: one stripe per month of black bear
# conflict calls (April 2011 to the latest month), from deep indigo (quiet
# months) through violet and lavender to honey (the busiest months).
#
# Input:  data/bccos_black_bear_monthly.csv (made by R/01_read_bccos.R)
# Output: figures/banner_stripes.png (a picture of the series, not a table;
#         in Git so the site can show it)
#
# Run from the project folder, in Terminal:  Rscript R/04_banner.R
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
})

monthly <- readr::read_csv("data/bccos_black_bear_monthly.csv", show_col_types = FALSE)
dir.create("figures", showWarnings = FALSE)

# Colour by each month's rank (percentile) rather than its raw count, so the
# colours spread evenly across the series and the busy summers show as bright
# honey stripes. Colours: project indigo shades, a vivid violet, the project
# lavender, and the project honey.
stripes <- monthly |>
  arrange(date) |>
  mutate(i = row_number(), pct = percent_rank(calls_received))

banner <- ggplot(stripes, aes(x = i, y = 1, fill = pct)) +
  geom_tile(width = 1) +
  scale_fill_gradientn(colours = c("#1E1440", "#4A3399", "#7B5CFF", "#B9AEF5", "#FFD166"),
                       values = c(0, 0.35, 0.6, 0.8, 1), guide = "none") +
  scale_x_continuous(expand = c(0, 0)) +
  scale_y_continuous(expand = c(0, 0)) +
  theme_void()

ggsave("figures/banner_stripes.png", banner, width = 16, height = 6, dpi = 150)
message("Saved figures/banner_stripes.png (", nrow(stripes), " months)")
