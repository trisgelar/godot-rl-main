import os
import pandas as pd
import statsmodels.api as sm
from statsmodels.formula.api import mixedlm
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns

# Ensure output directory exists
output_dir = 'result/mixedLM'
os.makedirs(output_dir, exist_ok=True)

# Load data
df = pd.read_csv('raw/data_raw_experiments.csv')

# Convert categorical variables
df['rl_condition'] = df['rl_condition'].astype('category')
df['swarm_size'] = df['swarm_size'].astype('category')
df['map_name'] = df['map_name'].astype('category')  # map_name as random effect
df['map_size'] = df['map_size'].astype('category')

# Define formula: fixed effects for rl_condition, swarm_size, map_size (categorical),
# random intercept for map_name to capture variability from different maps
formula = 'mean_convergen_speed ~ C(rl_condition) * C(swarm_size) * C(map_size)'

# Fit mixed effects model
md = mixedlm(formula, data=df, groups=df['map_name'])
mdf = md.fit()

# Save model summary to file
with open(os.path.join(output_dir, 'model_summary.txt'), 'w') as f:
    f.write(mdf.summary().as_text())

print(mdf.summary())

# Create a DataFrame with all combinations of factors for prediction
pred_df = pd.DataFrame([
    {'rl_condition': rl, 'swarm_size': size, 'map_size': msize}
    for rl in df['rl_condition'].cat.categories
    for size in df['swarm_size'].cat.categories
    for msize in df['map_size'].cat.categories
])

# Predict mean convergence speed (MTTF) using the fitted model
pred_df['predicted_MTTF'] = mdf.predict(pred_df)

# Save predictions to CSV
pred_df.to_csv(os.path.join(output_dir, 'predictions.csv'), index=False)

# Plot interaction
plt.figure(figsize=(10, 6))
sns.lineplot(data=pred_df, x='swarm_size', y='predicted_MTTF',
             hue='rl_condition', style='map_size', markers=True)

plt.title('Predicted Mean Time to Finish by RL Condition, Swarm Size, and Map Size')
plt.ylabel('Predicted Mean Time to Finish (MTTF)')
plt.xlabel('Swarm Size')
plt.legend(title='RL Condition / Map Size')

# Save plot to file
plt.savefig(os.path.join(output_dir, 'predicted_MTTF_plot.png'))
plt.show()
