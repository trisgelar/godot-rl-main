import gymnasium as gym
from stable_baselines3 import PPO
from stable_baselines3.common.evaluation import evaluate_policy

env = gym.make("LunarLander-v3", render_mode="rgb_array")
# env = gym.make("LunarLander-v3")

print("_____OBSERVATION SPACE_____ \n")
print("Observation Space Shape", env.observation_space.shape)
print("Sample observation", env.observation_space.sample())

print("\n _____ACTION SPACE_____ \n")
print("Action Space Shape", env.action_space.n)
print("Action Space Sample", env.action_space.sample())

model_name = "ppo-LunarLander-v3"
# model = PPO(
#     policy="MlpPolicy",
#     env=env,
#     n_steps=1024,
#     batch_size=64,
#     n_epochs=4,
#     gamma=0.999,
#     gae_lambda=0.98,
#     ent_coef=0.01,
#     verbose=1,
# )

# model.learn(total_timesteps=1000000,progress_bar=True)
# model.save(model_name)
# del model  # delete trained model to demonstrate loading

model = PPO.load(model_name, env=env)
mean_reward, std_reward = evaluate_policy(model, model.get_env(), n_eval_episodes=10)

# Enjoy trained agent
vec_env = model.get_env()
obs = vec_env.reset()
for i in range(1000):
    action, _states = model.predict(obs, deterministic=True)
    obs, rewards, dones, info = vec_env.step(action)
    vec_env.render("human")

# for _ in range(20):
#     action = env.action_space.sample()
#     print("Action taken:", action)
#     observation, reward, terminated, truncated, info = env.step(action)
#     # env.render()
#     print(f'observation : {observation}')
#     print(f'info : {info}')
#     print(f'reward : {reward}')
#     if terminated or truncated:
#         # Reset the environment
#         print("Environment is reset")
#         observation, info = env.reset()

# env.close()