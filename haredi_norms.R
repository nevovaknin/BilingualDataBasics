library(tidyverse)
#import data from data/haredim.xlsx
haredim <- readxl::read_excel("data/haredim.xlsx")
haredim

#filter Conservative from conservatism
filtered_haredim <- haredim %>%
  filter(conservatism == "Conservative")

#filter norms from filtered_haredim by selecting columns that end with "n"(norms)
# reshape to long format: one row per person x domain, with norm (_n) and self (_p) side by side
long <- filtered_haredim %>%
  mutate(id = row_number()) %>%
  select(id, ends_with("_n"), ends_with("_p")) %>%
  pivot_longer(-id,
               names_to = c("domain", "type"),
               names_pattern = "(.*?)\\s*_([np])$",
               values_to = "value") %>%
  pivot_wider(names_from = type, values_from = value) %>%
  rename(norm = n, self = p)

# Even among the most conservative subgroup, is the perceived norm more conservative than own position?
# points above the dashed line = norm rated higher than self
ggplot(long, aes(x = self, y = norm)) +
  geom_jitter(alpha = 0.5, width = 0.1, height = 0.1) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "red") +
  facet_wrap(~ domain) +
  labs(title = "Perceived Norms vs. Own Position (Conservative subgroup)",
       x = "Own position",
       y = "Perceived norm") +
  theme_minimal()

# mean difference (norm - self) per domain
long %>%
  group_by(domain) %>%
  summarise(mean_self = mean(self), mean_norm = mean(norm),
            diff = mean_norm - mean_self,
            p = t.test(norm, self, paired = TRUE)$p.value)

