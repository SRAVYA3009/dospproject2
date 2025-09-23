import gleam/otp/actor
import gleam/erlang/process
import gleam/list
import gleam/int
import gleam/float
import messages

// Gossip Actor State
pub type GossipState {
  GossipState(
    id: Int,
    neighbors: List(process.Subject(messages.Msg)),
    boss: process.Subject(messages.Msg),
    rumor_heard: Bool,
    hear_count: Int,
    max_hears: Int,
    is_active: Bool,  // Track if actor is actively gossiping
  )
}

// Push-Sum Actor State  
pub type PushSumState {
  PushSumState(
    id: Int,
    neighbors: List(process.Subject(messages.Msg)),
    boss: process.Subject(messages.Msg),
    s: Float,
    w: Float,
    ratio_history: List(Float),
    consecutive_stable: Int,
  )
}

// Spawn gossip actor
pub fn spawn_gossip_actor(
  id: Int, 
  neighbors: List(process.Subject(messages.Msg)),
  boss: process.Subject(messages.Msg)
) -> process.Subject(messages.Msg) {
  let initial_state = GossipState(
    id: id,
    neighbors: neighbors, 
    boss: boss,
    rumor_heard: False,
    hear_count: 0,
    max_hears: 10,
    is_active: False,
  )
  
  let assert Ok(started) = actor.new(initial_state)
    |> actor.on_message(handle_gossip_message)
    |> actor.start
    
  started.data
}

// Spawn push-sum actor
pub fn spawn_pushsum_actor(
  id: Int,
  neighbors: List(process.Subject(messages.Msg)), 
  boss: process.Subject(messages.Msg)
) -> process.Subject(messages.Msg) {
  let initial_state = PushSumState(
    id: id,
    neighbors: neighbors,
    boss: boss, 
    s: int.to_float(id), 
    w: 1.0,              
    ratio_history: [],
    consecutive_stable: 0,
  )
  
  let assert Ok(started) = actor.new(initial_state)
    |> actor.on_message(handle_pushsum_message) 
    |> actor.start
    
  started.data
}

// Handle gossip messages
fn handle_gossip_message(
  state: GossipState,
  message: messages.Msg,
) -> actor.Next(GossipState, messages.Msg) {
  case message {
    messages.SetNeighbors(neighbors) -> {
      actor.continue(GossipState(..state, neighbors: neighbors))
    }
    
    messages.Start -> {
      let new_state = GossipState(..state, rumor_heard: True, hear_count: 1, is_active: True)
      
      // Tell boss I heard the rumor
      process.send(state.boss, messages.WhoAmI(state.id))
      
      // Start continuous gossiping
      start_continuous_gossiping(new_state)
      actor.continue(new_state)
    }
    
    messages.Gossip -> {
      case state.rumor_heard {
        True -> {
          // Already heard it, increment count
          let new_count = state.hear_count + 1
          let new_state = GossipState(..state, hear_count: new_count)
          
          case new_count >= state.max_hears {
            True -> {
              // Stop gossiping but continue receiving
              let inactive_state = GossipState(..new_state, is_active: False)
              actor.continue(inactive_state)
            }
            False -> {
              // Continue gossiping if still active
              case state.is_active {
                True -> start_continuous_gossiping(new_state)
                False -> Nil
              }
              actor.continue(new_state)
            }
          }
        }
        False -> {
          // First time hearing rumor
          let new_state = GossipState(..state, rumor_heard: True, hear_count: 1, is_active: True)
          
          process.send(state.boss, messages.WhoAmI(state.id))
          start_continuous_gossiping(new_state)
          actor.continue(new_state)
        }
      }
    }
    
    _ -> actor.continue(state)
  }
}

// Handle push-sum messages
fn handle_pushsum_message(
  state: PushSumState,
  message: messages.Msg,
) -> actor.Next(PushSumState, messages.Msg) {
  case message {
    messages.SetNeighbors(neighbors) -> {
      actor.continue(PushSumState(..state, neighbors: neighbors))
    }
    
    messages.Start -> {
      process.send(state.boss, messages.WhoAmI(state.id))
      // Immediately start sending half values to neighbors
      send_pushsum_with_values(state, state.s /. 2.0, state.w /. 2.0)
      let new_state = PushSumState(..state, s: state.s /. 2.0, w: state.w /. 2.0)
      actor.continue(new_state)
    }
    
    messages.PushSum(received_s, received_w) -> {
      // Add received values to current values
      let total_s = state.s +. received_s
      let total_w = state.w +. received_w
      let current_ratio = total_s /. total_w
      
      // Update ratio history (keep last 3)
      let new_history = case list.length(state.ratio_history) >= 3 {
        True -> [current_ratio, ..list.take(state.ratio_history, 2)]
        False -> [current_ratio, ..state.ratio_history]
      }
      
      // Check convergence
      let converged = case list.length(new_history) >= 3 {
        True -> {
          case new_history {
            [r1, r2, r3, ..] -> {
              let diff1 = float.absolute_value(r1 -. r2)
              let diff2 = float.absolute_value(r2 -. r3)
              diff1 <. 0.0000000001 && diff2 <. 0.0000000001
            }
            _ -> False
          }
        }
        False -> False
      }
      
      let new_consecutive = case converged {
        True -> state.consecutive_stable + 1
        False -> 0
      }
      
      case converged && new_consecutive >= 3 {
        True -> {
          // Converged! Report and stop
          process.send(state.boss, messages.PushSum(total_s, total_w))
          process.send(state.boss, messages.PushSumConverged(state.id))
          actor.stop()
        }
        False -> {
          // Continue algorithm
          let keep_s = total_s /. 2.0
          let keep_w = total_w /. 2.0
          let send_s = total_s /. 2.0
          let send_w = total_w /. 2.0
          
          let new_state = PushSumState(
            ..state,
            s: keep_s,
            w: keep_w,
            ratio_history: new_history,
            consecutive_stable: new_consecutive,
          )
          
          send_pushsum_with_values(new_state, send_s, send_w)
          actor.continue(new_state)
        }
      }
    }
    
    _ -> actor.continue(state)
  }
}

// Start continuous gossiping pattern
fn start_continuous_gossiping(state: GossipState) -> Nil {
  case state.neighbors {
    [] -> Nil
    _ -> {
      // Send to multiple random neighbors for better spread
      gossip_to_multiple_neighbors(state, 3) // Send to up to 3 neighbors
    }
  }
}

// Send gossip to multiple random neighbors for better propagation
fn gossip_to_multiple_neighbors(state: GossipState, count: Int) -> Nil {
  case count <= 0 || list.is_empty(state.neighbors) {
    True -> Nil
    False -> {
      case get_random_neighbor(state.neighbors) {
        Ok(neighbor) -> {
          process.send(neighbor, messages.Gossip)
          // Continue with remaining count
          gossip_to_multiple_neighbors(state, count - 1)
        }
        Error(_) -> Nil
      }
    }
  }
}

// Send gossip to one random neighbor
fn gossip_to_random_neighbor(state: GossipState) -> Nil {
  case state.neighbors {
    [] -> Nil
    neighbors -> {
      case get_random_neighbor(neighbors) {
        Ok(neighbor) -> process.send(neighbor, messages.Gossip)
        Error(_) -> Nil
      }
    }
  }
}

// Schedule next gossip round - simplified version
fn schedule_next_gossip(state: GossipState, delay_ms: Int) -> Nil {
  // For now, just send immediately to keep it simple
  case state.is_active && state.hear_count < state.max_hears {
    True -> gossip_to_random_neighbor(state)
    False -> Nil
  }
}

// Send push-sum values to random neighbor
fn send_pushsum_with_values(state: PushSumState, send_s: Float, send_w: Float) -> Nil {
  case state.neighbors {
    [] -> Nil
    neighbors -> {
      case get_random_neighbor(neighbors) {
        Ok(neighbor) -> process.send(neighbor, messages.PushSum(send_s, send_w))
        Error(_) -> Nil
      }
    }
  }
}

// Get random neighbor using list shuffling
fn get_random_neighbor(neighbors: List(a)) -> Result(a, Nil) {
  case list.shuffle(neighbors) {
    [first, ..] -> Ok(first)
    [] -> Error(Nil)
  }
}