import gym
import numpy as np
import socket
import json
from gym import spaces

class PSOEnv(gym.Env):
    def __init__(self, host="127.0.0.1", port=5555):
        super(PSOEnv, self).__init__()

        # Action space: [w, c1, c2]
        self.action_space = spaces.Box(low=np.array([1.0, 0.0, 0.0],dtype=np.float32),
                                       high=np.array([3.0, 3.0, 3.0],dtype=np.float32), dtype=np.float32)

        # Observation space: [diversity value, iteration, mean velocity, finish ratio]
        self.observation_space = spaces.Box(low=-np.inf, high=np.inf, shape=(4,2), dtype=np.float32)

        # TCP connection setup
        self.host = host
        self.port = port
        self.socket = self._connect()

    def _connect(self):
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.connect((self.host, self.port))
        return s

    def _send(self, data):
        message = json.dumps(data).encode("utf-8")
        self.socket.sendall(message + b"\n")  # newline for delimiter

    def _receive(self, timeout=5):
        self.socket.settimeout(timeout)
        buffer = b""
        try:
            while b"\n" not in buffer:
                part = self.socket.recv(4096)
                if not part:
                    raise ConnectionError("Socket connection closed by server")
                buffer += part
        except socket.timeout:
            return None  # Return None if timeout occurs
        finally:
            self.socket.settimeout(None)
        data_str = buffer.decode("utf-8").strip()
        if not data_str:
            return None  # Prevent JSONDecodeError if string is empty
        try:
            return json.loads(data_str)
        except json.JSONDecodeError as e:
            print(f"(⚠️ JSON decode error): {e} | Raw: {repr(data_str)}")
            return None


    def step(self, action):
        action = np.clip(action, self.action_space.low, self.action_space.high)
        # Send action: [w, c1, c2]
        self._send({"action": action.tolist()})

        # Receive observation, reward, done
        data = self._receive()
        obs = np.array(data["obs"], dtype=np.float32)
        reward = float(data["reward"])
        done = bool(data["done"])
        info = data.get("info", data["info"] if "info" in data else {})

        return obs, reward, done, info

    def reset(self):
        self._send({"reset": True})
        data = self._receive()
        if data is None:
            raise RuntimeError("No data received from environment during reset.")
        obs = np.array(data["obs"], dtype=np.float32)
        return obs

    def close(self):
        self.socket.close()
