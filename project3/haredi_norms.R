library(tidyverse)

# Works when run from the project folder or from inside project3/
data_dir <- if (!dir.exists("data") && dir.exists("../data")) "../data" else "data"
out_dir <- if (dir.exists("project3")) "project3/figures" else "figures"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Data ------------------------------------------------------------------

# Bloy & Malovicki-Yaffe (2026), Study 1. https://doi.org/10.1093/pnasnexus/pgag355
# Downloaded from the paper's OSF page and saved as data/haredim.xlsx:
# https://osf.io/wcazp/overview?view_only=314d82dca40149b29bd0f87f199282df
haredim <- readxl::read_excel(file.path(data_dir, "haredim.xlsx")) |>
  rename(Modesty_n = `Modesty _n`, Modesty_p = `Modesty _p`)

# Variables ending in _p are private attitudes, _n are perceived norms (1 to 6).
# Higher = MORE conservative for Authority and Modesty.
# Higher = LESS conservative for Israeli identity and Autonomy, flip those
# two (1 becomes 6, 6 becomes 1). Now higher always means more conservative.
flip <- function(x) 7 - x
haredim <- haredim |>
  mutate(across(c(starts_with("Israeli_Identity"), starts_with("Autonomy")), flip))

# Mean and 95% CI from a one-sample t-test. One observation = one participant.
mean_ci <- function(x) {
  test <- t.test(x) |> parameters::model_parameters()
  tibble(mean = mean(x), low = test$CI_low, high = test$CI_high)
}

# Graph 1 ---------------------------------------------------------------

# Every participant answered both questions, so the comparison is within
# participants: one difference (perceived norm - own position) per participant.
graph1 <- haredim |>
  filter(conservatism == "Conservative") |>
  transmute(
    `Rabbinic authority` = Authority_n - Authority_p,
    Modesty              = Modesty_n - Modesty_p,
    `Israeli identity`   = Israeli_Identity_n - Israeli_Identity_p,
    `Personal autonomy`  = Autonomy_n - Autonomy_p
  ) |>
  pivot_longer(everything(), names_to = "domain", values_to = "difference") |>
  group_by(domain) |>
  summarise(mean_ci(difference))
graph1

# Dots: mean difference among Conservative participants, in each domain.
# Lines: 95% CI of that mean difference. One observation = one participant.
# Right of the dashed line = the norm is seen as more conservative than oneself.
fig_1 <- ggplot(graph1, aes(x = mean, y = fct_reorder(domain, mean))) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_pointrange(aes(xmin = low, xmax = high), colour = "#0072B2") +
  labs(
    title = "Even the most conservative subgroup sees the norm\nas more conservative than itself",
    x     = "How much more conservative the norm seems than oneself\n(points on a 1-6 scale, 0 = no difference)",
    y     = NULL
  ) +
  theme_bw(base_size = 14)
fig_1
ggsave(file.path(out_dir, "haredi_norms_1.png"), fig_1, width = 23, height = 12, units = "cm", dpi = 300)

# Graph 2 ---------------------------------------------------------------

graph2 <- haredim |>
  mutate(
    norm = (Authority_n + Modesty_n + Israeli_Identity_n + Autonomy_n) / 4,
    subgroup = factor(
      conservatism,
      levels = c("Modern", "Mod-Modern", "Mod-Conservative", "Conservative"),
      labels = c("Modern", "Moderate-\nModern", "Moderate-\nConservative", "Conservative")
    )
  ) |>
  group_by(subgroup) |>
  summarise(mean_ci(norm), n = n())
graph2

# Dots: mean perceived norm (average of the four domains) in each subgroup.
# Lines: 95% CI of that mean. One observation = one participant.
# This headline is weaker than the first one: the Modern mean is the highest, but
# that subgroup is small, so its interval is wide and overlaps the other three.
fig_2 <- ggplot(graph2, aes(x = subgroup, y = mean)) +
  geom_pointrange(aes(ymin = low, ymax = high), colour = "#0072B2") +
  geom_text(aes(y = low, label = paste0("n = ", n)), nudge_y = -0.05) +
  labs(
    title = "The most modern Haredim see the norm as most conservative",
    x     = "Participants' own subgroup",
    y     = "Perceived norm\n(1-6 scale, higher = more conservative)"
  ) +
  theme_bw(base_size = 14)
fig_2
ggsave(file.path(out_dir, "haredi_norms_2.png"), fig_2, width = 23, height = 13, units = "cm", dpi = 300)
