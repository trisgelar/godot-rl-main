import pandas as pd
import statsmodels.api as sm
from statsmodels.formula.api import ols

# Load the dataset
df = pd.read_csv('raw/data_raw_experiments.csv')

# Ensure categorical variables are treated as such
df['rl_condition'] = df['rl_condition'].astype('category')
df['swarm_size'] = df['swarm_size'].astype('category')
df['map_size'] = df['map_size'].astype('category')

# ANOVA for mean convergence speed
model_convergence = ols('mean_convergen_speed ~ C(rl_condition) * C(swarm_size) * C(map_size)', data=df).fit()
anova_convergence = sm.stats.anova_lm(model_convergence, typ=2)

# ANOVA for mean diversity value
model_diversity = ols('mean_diversity_value ~ C(rl_condition) * C(swarm_size) * C(map_size)', data=df).fit()
anova_diversity = sm.stats.anova_lm(model_diversity, typ=2)

# Save the ANOVA results to CSV files
anova_convergence.to_csv('result/anova_convergence.csv')
anova_diversity.to_csv('result/anova_diversity.csv')

# Optional: Print results to console
print("ANOVA Results for Mean Convergence Speed:")
print(anova_convergence)
print("\nANOVA Results for Mean Diversity Value:")
print(anova_diversity)
