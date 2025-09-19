import pandas as pd
import os
from statsmodels.stats.multicomp import pairwise_tukeyhsd

# Load the dataset
df = pd.read_csv('raw/data_raw_experiments.csv')

# Ensure categorical variables are treated as such
df['rl_condition'] = df['rl_condition'].astype('category')
df['swarm_size'] = df['swarm_size'].astype('category')

# Base output folder
base_output_folder = 'result'

# Create output subfolders for convergence and diversity
convergence_folder = os.path.join(base_output_folder, 'convergence')
diversity_folder = os.path.join(base_output_folder, 'diversity')

os.makedirs(convergence_folder, exist_ok=True)
os.makedirs(diversity_folder, exist_ok=True)

def run_tukey_and_save(df, value_col, output_folder, prefix):
    # 1) Compare within same swarm size (RL condition comparison)
    for swarm in df['swarm_size'].cat.categories:
        subset = df[df['swarm_size'] == swarm]
        if subset['rl_condition'].nunique() > 1:
            tukey = pairwise_tukeyhsd(endog=subset[value_col],
                                      groups=subset['rl_condition'],
                                      alpha=0.05)
            tukey_df = pd.DataFrame(data=tukey._results_table.data[1:], columns=tukey._results_table.data[0])
            file_name = f'{prefix}_within_swarm_{swarm}.csv'
            tukey_df.to_csv(os.path.join(output_folder, file_name), index=False)
            print(f'Saved {value_col} RL condition comparison within swarm size {swarm} to {file_name}')

    # 2) Compare within same RL condition (Swarm size comparison)
    for rl in df['rl_condition'].cat.categories:
        subset = df[df['rl_condition'] == rl]
        if subset['swarm_size'].nunique() > 1:
            tukey = pairwise_tukeyhsd(endog=subset[value_col],
                                      groups=subset['swarm_size'],
                                      alpha=0.05)
            tukey_df = pd.DataFrame(data=tukey._results_table.data[1:], columns=tukey._results_table.data[0])
            file_name = f'{prefix}_within_rl_{rl}.csv'
            tukey_df.to_csv(os.path.join(output_folder, file_name), index=False)
            print(f'Saved {value_col} swarm size comparison within RL condition {rl} to {file_name}')

# Run for convergence speed
run_tukey_and_save(df, 'mean_convergen_speed', convergence_folder, 'tukey_convergence')

# Run for diversity value
run_tukey_and_save(df, 'mean_diversity_value', diversity_folder, 'tukey_diversity')
