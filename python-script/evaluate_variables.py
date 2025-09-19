import json
import numpy as np
import os
import pandas as pd
import openpyxl
import csv


def export_to_csv(data,filename="result"):
    with open(f'{filename}.csv', 'w', newline='') as csvfile:
        # Automatically get headers from keys of first dict
        fieldnames = data[0].keys()
        writer = csv.DictWriter(csvfile, fieldnames=fieldnames)

        writer.writeheader()
        writer.writerows(data)
def analyze_distribution(values, threshold=1):
    """
    Analyze the distribution of a numeric list.
    Args:
        values (list or np.ndarray): The list of numeric values to analyze.
        threshold (float): The number of standard deviations to use as a cutoff.
    Returns:
        dict: A dictionary with mean, std_dev, within_threshold list, and beyond_threshold list.
    """
    values = np.array(values)
    mean_val = np.mean(values)
    std_dev = np.std(values)

    deviation = np.abs(values - mean_val)
    within_mask = deviation <= threshold * std_dev
    beyond_mask = ~within_mask

    within_threshold = values[within_mask].tolist()
    beyond_threshold = values[beyond_mask].tolist()

    return {
        "mean": mean_val,
        "std_dev": std_dev,
        "within_threshold": within_threshold,
        "beyond_threshold": beyond_threshold
    }
def load_latest_json_data(swarm_size, model, map_name, base_path):
    """
    Load the latest modified JSON file from the given path based on swarm_size, model, and map_name.

    Args:
        swarm_size (str or int): Swarm size value.
        model (str): Model name.
        map_name (str): Map identifier.
        base_path (str): Base directory path (default is './../main/data').

    Returns:
        dict: Loaded JSON data.

    Raises:
        FileNotFoundError: If the directory or files don't exist.
        ValueError: If no JSON files are found.
    """
    print(f'=== swarm size ({swarm_size})=====')
    print(f'=== map ({map_name})=====')

    json_path = os.path.join(base_path, str(swarm_size), model, map_name)

    if not os.path.exists(json_path):
        raise FileNotFoundError(f"Directory does not exist: {json_path}")

    # Get all files in the directory
    files = [f for f in os.listdir(json_path) if os.path.isfile(os.path.join(json_path, f))]

    if not files:
        raise ValueError(f"No files found in directory: {json_path}")

    # Sort files by modification time, newest first
    files_sorted = sorted(files, key=lambda f: os.path.getmtime(os.path.join(json_path, f)), reverse=True)

    filename = files_sorted[0]
    file_path = os.path.join(json_path, filename)

    print(f'path : {file_path}')

    with open(file_path, 'r') as file:
        data = json.load(file)

    return data

def export_json(array_of_dicts, output_path, indent=2):
    """
    Export a list of dictionaries to a JSON file.

    Args:
        array_of_dicts (list): List of dictionaries to export.
        output_path (str): Full path (including filename) to save the JSON file.
        indent (int): Indentation level for JSON (default is 2).

    Returns:
        bool: True if export succeeds, False otherwise.
    """
    try:
        os.makedirs(os.path.dirname(output_path), exist_ok=True)
        with open(output_path, 'w') as f:
            json.dump(array_of_dicts, f, indent=indent)
        print(f"Exported JSON to {output_path}")
        return True
    except Exception as e:
        print(f"Failed to export JSON: {e}")
        return False

swarm_sizes = [5,15,25]
models= ["no-model","model_1d","model_1f"]
maps = [
        {
            "base_map" : "L",
            "seeds" : [7,8,9,10]
        },
        {
            "base_map" : "M",
            "seeds" : [7,8,9,10]
        },
        {
            "base_map" : "H",
            "seeds" : [5,6]
        }
]
base_path='./../main/data'
np_array_result = []
data_anova = []
for model in models:
    result = []
    for swarm_size in swarm_sizes:
        for map in maps:
            for seed in map["seeds"]:
                map_name = f'{map["base_map"]}_{seed}'
                data = load_latest_json_data(swarm_size,model,map_name,base_path)

                # Convert list of dicts to structured NumPy array
                dtype = [(key, 'O') for key in data[0].keys()]  # Object type for all
                structured_array = np.array([tuple(d.values()) for d in data], dtype=dtype)

                # List column names
                columns = structured_array.dtype.names

                print(columns)
                count = sum(1 for d in data if d['convergen_speed'] < 0)
                print(f'not convergen : {count}')
                # Extract values for fields from filtered data
                convergen_speed_values = np.array([d['convergen_speed'] for d in data])
                diversity_values_mean = np.array([d['diversity_values_mean'] for d in data])
                final_objective_val = np.array([d['final_objective_val'] for d in data])
                particles_finish_times = np.array(data[0]['particles_finished_time'])
                print("[Mean convergen speed, mean diversity_values, mean final_objective, mean particles finished time]")
                print("===== Unfiltered =====")
                result.append({
                    "swarm_size" : swarm_size,
                    "map" : map_name,
                    "mean_convergen_speed" : np.mean(convergen_speed_values),
                    "mean_diversity_value" : np.mean(diversity_values_mean)
                    })
                for iteration,content in enumerate(data):
                    data_anova.append({
                        "run_id" : iteration+1,
                        "rl_condition" : "without" if model == "no-model" else "with",
                        "swarm_size" : swarm_size,
                        "map_name" : map_name,
                        "map_size" : map["base_map"],
                        "mean_convergen_speed" : content["convergen_speed"],
                        "mean_diversity_value" : content["diversity_values_mean"]
                    })
                #print(np.mean(final_objective_val))
                #print(np.mean(particles_finish_times))


                result_analyze = analyze_distribution(values=convergen_speed_values,threshold=1)
                print(f'convergen speed mean : {result_analyze["mean"]}')
                print(f'standard deviation : {result_analyze["std_dev"]}')
                print(f'within threshold ({len(result_analyze["within_threshold"])}): {result_analyze["within_threshold"]}')
                print(f'beyond threshold ({len(result_analyze["beyond_threshold"])}): {result_analyze["beyond_threshold"]}')


    #            # Extract the 'score' field
    #            data_filtered = [d for d in data if d['convergen_speed'] > 0]
    #
    #            # Extract values for fields from filtered data
    #            convergen_speed_values = np.array([d['convergen_speed'] for d in data_filtered])
    #            diversity_values_mean = np.array([d['diversity_values_mean'] for d in data_filtered])
    #            final_objective_val = np.array([d['final_objective_val'] for d in data_filtered])
    #            particles_finish_times = np.array(data[0]['particles_finished_time'])
    #
    #            print("===== Filtered convergen value > 0 =====")
    #            print(np.mean(convergen_speed_values))
    #            print(np.mean(diversity_values_mean))
    #            print(np.mean(final_objective_val))
    #            print(np.mean(particles_finish_times))
    #
    #            result_analyze = analyze_distribution(values=convergen_speed_values,threshold=1)
    #            print(f'convergen speed mean : {result_analyze["mean"]}')
    #            print(f'standard deviation : {result_analyze["std_dev"]}')
    #            print(f'within threshold ({len(result_analyze["within_threshold"])}): {result_analyze["within_threshold"]}')
    #            print(f'beyond threshold ({len(result_analyze["beyond_threshold"])}): {result_analyze["beyond_threshold"]}')
    export_json(result,f'./result_{model}.json')
    np_array_result.append({"model" : model,"data" : pd.DataFrame(result)})
export_to_csv(data_anova,"data_raw_experiments")
for n_arr in np_array_result:
    print(n_arr["model"])
    print(n_arr["data"])
    n_arr["data"].to_excel(f'output_{n_arr["model"]}.xlsx', index=False)

