from pso_env import PSOEnv
from ddpg import DDPG
import numpy as np
import argparse

env = PSOEnv(port=7001)
ddpg = DDPG(
    state_dim=4,
    action_dim=3,
    action_space=env.action_space,
)

parser = argparse.ArgumentParser(description="Script with model code argument.")

# Add the --model-name argument
parser.add_argument('--model-code', type=str, required=True, help='Model code to use.')

# Parse the arguments
args = parser.parse_args()
    
model_code = "1f"
if args.model_code:
    model_code = args.model_code
directory = f'model/model_{model_code}'
ddpg.load(directory=directory, filename="64_1000")
json_logs = []
batch_size = 64
iteration = 50
total_maps = 12
swarm_size = [5,15,25]
for size in swarm_size:
    for i in range(total_maps):
        for j in range(iteration):
            print(f'size : {size}; map : {i} iteration : {j}')
            state = env.reset()
            episode_reward= 0

            while True:
                action = ddpg.select_action(np.array(state))
                action = np.clip(action, 0, 3)  # limit w, c1, c2
                next_state, reward, done, info = env.step(action)
                state = next_state
                episode_reward += reward
                if done:
                    print(f'map : {i+1}\niteration {j+1}\n{info}')
                    break

