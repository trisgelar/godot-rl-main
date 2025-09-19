from pso_env import PSOEnv
from ddpg import DDPG
import numpy as np
import logging
import sys
import os
import argparse

env = PSOEnv(port=7001)
ddpg = DDPG(
    state_dim=4,
    action_dim=3,
    action_space=env.action_space,
)

logger = logging.getLogger("realtime_logger")
logger.setLevel(logging.DEBUG)
formatter = logging.Formatter('%(asctime)s - %(levelname)s - %(message)s')

model_code = "1g"
directory = f'model/model_{model_code}'

class RealTimeFileHandler(logging.FileHandler):
    def emit(self, record):
        super().emit(record)
        self.flush()

log_filename = f"logs/log_{model_code}.txt"
# Delete the file once at the beginning to replace it
if os.path.exists(log_filename):
    os.remove(log_filename)
file_handler = RealTimeFileHandler(f'logs/log_{model_code}.txt', mode="a")
file_handler.setLevel(logging.DEBUG)
file_handler.setFormatter(formatter)

logger.addHandler(file_handler)

def save_model(ddpg, batch_size, episode):
    filename = f"{batch_size}_{episode}"
    logger.info(f"Saving model as '{filename}'...")
    ddpg.save(directory=directory, filename=filename)
    logger.info(f"Model saved to '{directory}/{filename}'")

parser = argparse.ArgumentParser()
parser.add_argument('--continue', type=int, dest='continue_value', help='Continue from this number')

args = parser.parse_args()

episodes = 1200
batch_size = 64

model_prev_episode = 0
if "continue_value" in args and args.continue_value:
    model_prev_episode = args.continue_value
    ddpg.load(directory,f'{batch_size}_{model_prev_episode}')

episodes = 1000
batch_size = 64
for ep in range(episodes):
    logger.info(f'episode {ep} started')
    state = env.reset()
    episode_reward = 0

    while True:
        action = ddpg.select_action(np.array(state),0.25)
        action = np.clip(action, 0, 3)  # limit w, c1, c2
        next_state, reward, done, info = env.step(action)
        ddpg.replay_buffer.add(state, action, reward, next_state, done)
        state = next_state
        episode_reward += reward

        if len(ddpg.replay_buffer.buffer) > batch_size:
            ddpg.train(batch_size)

        if done:
            logger.info(f'episode {ep} reward : {episode_reward}')
            break
    if (ep + 1) % 100 == 0:
        save_model(ddpg, batch_size, ep + 1)

    logger.info(f"Episode {ep}: Total Reward: {episode_reward:.2f}")
# Save the model
save_model(ddpg, batch_size, ep + 1)
