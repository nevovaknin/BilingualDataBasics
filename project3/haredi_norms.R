library(tidyverse)

# Works when run from the project folder or from inside project3/
data_dir <- if (dir.exists("data")) "data" else "../data"
out_dir <- if (dir.exists("project3")) "project3/figures" else "figures"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

haredim <- readxl::read_excel(file.path(data_dir, "haredim.xlsx")) |>
  rename(Modesty_n = `Modesty _n`, Modesty_p = `Modesty _p`)

# Higher = more conservative for Authority and Modesty.
# Higher = LESS conservative for Israeli identity and Autonomy, so flip them (1-6 scale -> 7 - x)
# Now higher always means more conservative.
flip <- function(x) 7 - x
haredim <- haredim |>
  mutate(across(c(starts_with("Israeli_Identity"), starts_with("Autonomy")), flip))

# Mean and 95% CI, where one observation = one participant
mean_ci <- function(x) {
  m <- mean(x)
  half <- qt(0.975, length(x) - 1) * sd(x) / sqrt(length(x))
  tibble(mean = m, low = m - half, high = m + half)
}

# Graph 1 ---------------------------------------------------------------
# Dots: mean of (perceived norm - own position) among Conservative participants, per domain.
# Lines: 95% CI of that mean. One observation = one participant.
# Right of the dashed line = the norm is seen as more conservative than oneself.
graph1 <- haredim |>
  filter(conservatism == "Conservative") |>
  transmute(Authority         = Authority_n - Authority_p,
            Modesty           = Modesty_n - Modesty_p,
            `Israeli identity` = Israeli_Identity_n - Israeli_Identity_p,
            Autonomy          = Autonomy_n - Autonomy_p) |>
  pivot_longer(everything(), names_to = "domain") |>
  group_by(domain) |>
  reframe(mean_ci(value))

ggplot(graph1, aes(x = mean, y = reorder(domain, mean))) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_pointrange(aes(xmin = low, xmax = high), color = "#0072B2") +
  labs(title = str_wrap("Even the most conservative subgroup sees the norm as more conservative than itself", 60),
       x = "Perceived norm minus own position (points more conservative)",
       y = NULL) +
  theme_minimal(base_size = 14)
ggsave(file.path(out_dir, "haredi_norms_1.png"), width = 9, height = 4.5, dpi = 300, bg = "white")

# Graph 2 ---------------------------------------------------------------
# Dots: mean perceived norm (averaged over the four domains) in each subgroup.
# Lines: 95% CI of that mean. One observation = one participant.
graph2 <- haredim |>
  mutate(norm = (Authority_n + Modesty_n + Israeli_Identity_n + Autonomy_n) / 4,
         conservatism = factor(conservatism,
                               levels = c("Modern", "Mod-Modern", "Mod-Conservative", "Conservative"))) |>
  group_by(conservatism) |>
  reframe(mean_ci(norm))

ggplot(graph2, aes(x = conservatism, y = mean)) +
  geom_pointrange(aes(ymin = low, ymax = high), color = "#0072B2") +
  labs(title = "The most modern Haredim see the norm as most conservative",
       x = "Own subgroup (from most modern to most conservative)",
       y = "Perceived norm (higher = more conservative)") +
  theme_minimal(base_size = 14)
ggsave(file.path(out_dir, "haredi_norms_2.png"), width = 9, height = 5, dpi = 300, bg = "white")
