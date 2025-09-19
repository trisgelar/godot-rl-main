import torch
import torch.nn as nn
import torch.optim as optim
import numpy as np
import random
from collections import deque
import os
# Actor Network
class Actor(nn.Module):
    def __init__(self, state_dim, action_dim,action_space):
        super(Actor, self).__init__()
        self.l1 = nn.Linear(state_dim, 64)
        self.l2 = nn.Linear(64, 64)
        self.l3 = nn.Linear(64, 64)
        self.l4 = nn.Linear(64, 64)
        self.l5 = nn.Linear(64, 64)
        self.l6 = nn.Linear(64, action_dim)
        action_high = torch.tensor(action_space.high, dtype=torch.float32)
        action_low = torch.tensor(action_space.low, dtype=torch.float32)
        self.register_buffer("action_high", action_high)
        self.register_buffer("action_low", action_low)

    def forward(self, state):
        x = torch.relu(self.l1(state))
        x = torch.relu(self.l2(x))
        x = torch.relu(self.l3(x))
        x = torch.relu(self.l4(x))
        x = torch.relu(self.l5(x))
        x = torch.tanh(self.l6(x))
        return 0.5 * (x + 1) * (self.action_high - self.action_low) + self.action_low

# Critic Network
class Critic(nn.Module):
    def __init__(self, state_dim, action_dim):
        super(Critic, self).__init__()
        self.l1 = nn.Linear(state_dim + action_dim, 64)
        self.l2 = nn.Linear(64, 64)
        self.l3 = nn.Linear(64, 64)
        self.l4 = nn.Linear(64, 64)
        self.l5 = nn.Linear(64, 64)
        self.l6 = nn.Linear(64, 1)

    def forward(self, state, action):
        x = torch.cat([state, action], 1)
        x = torch.relu(self.l1(x))
        x = torch.relu(self.l2(x))
        x = torch.relu(self.l3(x))
        x = torch.relu(self.l4(x))
        x = torch.relu(self.l5(x))
        x = self.l6(x)
        return x

# Replay Buffer
class ReplayBuffer:
    def __init__(self, max_size=1e6):
        self.buffer = deque(maxlen=int(max_size))

    def add(self, state, action, reward, next_state, done):
        self.buffer.append((state, action, reward, next_state, float(done)))

    def sample(self, batch_size):
        batch = random.sample(self.buffer, batch_size)
        state, action, reward, next_state, done = map(np.array, zip(*batch))
        return (torch.FloatTensor(state),
                torch.FloatTensor(action),
                torch.FloatTensor(reward).unsqueeze(1),
                torch.FloatTensor(next_state),
                torch.FloatTensor(done).unsqueeze(1))

# DDPG Agent
class DDPG:
    def __init__(self, state_dim, action_dim, action_space, tau=0.005, gamma=0.99):
        self.actor = Actor(state_dim, action_dim, action_space)
        self.actor_target = Actor(state_dim, action_dim, action_space)
        self.actor_target.load_state_dict(self.actor.state_dict())

        self.critic = Critic(state_dim, action_dim)
        self.critic_target = Critic(state_dim, action_dim)
        self.critic_target.load_state_dict(self.critic.state_dict())

        self.action_space = action_space
        self.actor_optimizer = optim.Adam(self.actor.parameters(), lr=1e-3)
        self.critic_optimizer = optim.Adam(self.critic.parameters(), lr=1e-3)

        self.replay_buffer = ReplayBuffer()
        self.tau = tau
        self.gamma = gamma

    def select_action(self, state, noise_scale=0.25):
        state = torch.FloatTensor(state.reshape(1, -1))
        action = self.actor(state).detach().cpu().numpy()[0]

        # Add noise (per-dimension Gaussian)
        noise = noise_scale * (self.action_space.high - self.action_space.low) * np.random.randn(*action.shape)
        action = action + noise

        # Clip to ensure actions stay within valid bounds
        action = np.clip(action, self.action_space.low, self.action_space.high)
        return action

    def train(self, batch_size=64):
        state, action, reward, next_state, done = self.replay_buffer.sample(batch_size)

        # Critic loss
        target_Q = self.critic_target(next_state, self.actor_target(next_state))
        target_Q = reward + ((1 - done) * self.gamma * target_Q).detach()

        current_Q = self.critic(state, action)

        critic_loss = nn.MSELoss()(current_Q, target_Q)

        self.critic_optimizer.zero_grad()
        critic_loss.backward()
        self.critic_optimizer.step()

        # Actor loss
        actor_loss = -self.critic(state, self.actor(state)).mean()

        self.actor_optimizer.zero_grad()
        actor_loss.backward()
        self.actor_optimizer.step()

        # Soft update
        for param, target_param in zip(self.critic.parameters(), self.critic_target.parameters()):
            target_param.data.copy_(self.tau * param.data + (1 - self.tau) * target_param.data)

        for param, target_param in zip(self.actor.parameters(), self.actor_target.parameters()):
            target_param.data.copy_(self.tau * param.data + (1 - self.tau) * target_param.data)

    def save(self, directory="model", filename="ddpg"):
        if not os.path.exists(directory):
            os.makedirs(directory)

        torch.save(self.actor.state_dict(), os.path.join(directory, f"{filename}_actor.pth"))
        torch.save(self.critic.state_dict(), os.path.join(directory, f"{filename}_critic.pth"))
        torch.save(self.actor_target.state_dict(), os.path.join(directory, f"{filename}_actor_target.pth"))
        torch.save(self.critic_target.state_dict(), os.path.join(directory, f"{filename}_critic_target.pth"))

    def load(self, directory="model", filename="ddpg"):
        actor_path = os.path.join(directory, f"{filename}_actor.pth")
        critic_path = os.path.join(directory, f"{filename}_critic.pth")
        actor_target_path = os.path.join(directory, f"{filename}_actor_target.pth")
        critic_target_path = os.path.join(directory, f"{filename}_critic_target.pth")

        if os.path.exists(actor_path):
            self.actor.load_state_dict(torch.load(actor_path))
        else:
            print(f"Actor model file not found: {actor_path}")

        if os.path.exists(critic_path):
            self.critic.load_state_dict(torch.load(critic_path))
        else:
            print(f"Critic model file not found: {critic_path}")

        if os.path.exists(actor_target_path):
            self.actor_target.load_state_dict(torch.load(actor_target_path))
        else:
            print(f"Actor target model file not found: {actor_target_path}")

        if os.path.exists(critic_target_path):
            self.critic_target.load_state_dict(torch.load(critic_target_path))
        else:
            print(f"Critic target model file not found: {critic_target_path}")
