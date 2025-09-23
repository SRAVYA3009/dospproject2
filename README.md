Project-2 Gossip Protocol

## 👥 Team Members
- Valluri Sri Sravya  
- Lokesh Vaddi


## ✅ What is Working
- Gossip protocol for rumor spreading  
- Push-Sum protocol for average computation  
- Four topologies implemented:
  - Full
  - 3D Grid
  - Line
  - Imperfect 3D Grid  
- Convergence detection and runtime measurement using system timestamps.  

---

## 📊 Largest Network Sizes Tested
| Topology     | Gossip (nodes) | Push-Sum (nodes) |
|--------------|----------------|------------------|
| Full         | 1000           | 1000             |
| 3D Grid      | 729            | 1000             |
| Line         | 20000          | 500              |
| Imperfect 3D | 1000           | 900              |

---

## 📜 Algorithms

### Gossip
- One actor starts with a rumor.  
- At each step, it forwards the rumor to a random neighbor.  
- Each actor stops after hearing the rumor 10 times.  

### Push-Sum
- Each actor maintains `(s, w)` with initial `(id, 1)`.  
- When sending, splits `(s, w)` in half: keeps half, sends half.  
- Estimate is `s/w`.  
- Converges when `s/w` stabilizes within `1e-10` over 3 consecutive rounds.  

### Topologies
- **Full**: All-to-all connectivity.  
- **3D Grid**: max 6 neighbors (grid-based).  
- **Line**: Only left/right neighbors.  
- **Imperfect 3D**: 3D grid + one random neighbor.  

---

## ⚙️ Main Functions

### Boss
- `start/3`: Sets up actors, assigns neighbors, begins protocol.  
- `handle_boss_message`: Receives convergence reports and prints results.  

### Gossip
- `spawn_gossip_actor/3`: Creates gossip actor.  
- `handle_gossip_message`: Handles rumor reception & forwarding.  
- `start_continuous_gossiping`: Keeps sending rumor until max limit.  

### Push-Sum
- `spawn_pushsum_actor/3`: Creates push-sum actor.  
- `handle_pushsum_message`: Handles `(s,w)` reception, updates ratio, checks convergence.  
- `send_pushsum_with_values`: Splits `(s,w)` and sends half to neighbor.  

---

## ▶️ Running
```bash
gleam run <numNodes> <topology> <algorithm>
