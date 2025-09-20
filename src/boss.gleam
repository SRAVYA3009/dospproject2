import gleam/int
import gleam/list
import gleam/io
import gleam/dict
import gleam/otp/actor
import gleam/erlang/process
import messages
import actor as my_actor
import topology
import gleam/result
import gleam/otp/system

pub type BossState {
  BossState(
    total_nodes: Int,
    terminated: Int,
    start_time: Int,
    seen: List(Int),
  )
}

// Boss launches actors, wires topology, starts protocol, measures time, collects Terminated signals
pub fn start(num_nodes: Int, topo: String, algorithm: String) {
  // Build neighbor index lists
  let neighbor_indices = topology.build_topology(num_nodes, topo)
  
  // Create a map from node index to neighbor indices
  let neighbor_map = dict.from_list(neighbor_indices)
  
  // Start boss actor to coordinate everything
  let assert Ok(boss_started) = 
    actor.new(BossState(num_nodes, 0, current_time_millis(), []))
    |> actor.on_message(handle_boss_message)
    |> actor.start
  
  let boss_subject = boss_started.data
  
  // First pass: create all actor subjects
  let actor_results = list.range(0, num_nodes - 1)
  |> list.map(fn(i) {
    case algorithm {
      "gossip" -> my_actor.spawn_gossip_actor(i, [], boss_subject)
      _ -> my_actor.spawn_pushsum_actor(i, [], boss_subject)
    }
  })
  
  // Filter successful actor starts and get subjects
  let actor_subjects = actor_results
  
  // Create actor map for easy lookup - this may need adjustment
  let actor_map = list.index_map(actor_subjects, fn(subject, i) { #(i, subject) })
  |> dict.from_list()
  
  // Now we need to recreate actors with proper neighbor subjects
  let final_actor_results = list.range(0, num_nodes - 1)
  |> list.map(fn(i) {
    let neighbor_ids = dict.get(neighbor_map, i) |> result.unwrap([])
    let neighbor_subjects = list.filter_map(neighbor_ids, fn(neighbor_id) {
      dict.get(actor_map, neighbor_id)
    })
    
    case algorithm {
      "gossip" -> my_actor.spawn_gossip_actor(i, neighbor_subjects, boss_subject)
      _ -> my_actor.spawn_pushsum_actor(i, neighbor_subjects, boss_subject)
    }
  })
  
  let final_actors = final_actor_results
  
  // Pick the first actor to start
  case list.first(final_actors) {
    Ok(start_subject) -> {
      // Send start message
      process.send(start_subject, messages.Start)
    }
    Error(_) -> {
      io.println("No actors to start")
    }
  }
  
  // Let the boss handle the monitoring
  Nil
}

// Handle messages for boss actor
fn handle_boss_message(
  state: BossState,
  message: messages.Msg,
) -> actor.Next(BossState, messages.Msg) {
  case state.terminated >= state.total_nodes {
    True -> {
      let took = current_time_millis() - state.start_time
      io.println("Converged in " <> int.to_string(took) <> " ms.")
      actor.continue(state)
    }
    False -> {
      case message {
        messages.WhoAmI(id) -> {
          let new_seen = case list.contains(state.seen, id) {
            True -> state.seen
            False -> [id, ..state.seen]
          }
          actor.continue(BossState(..state, seen: new_seen))
        }
        
        messages.Terminated -> {
          let new_terminated = state.terminated + 1
          let new_state = BossState(..state, terminated: new_terminated)
          
          // Check if we've reached convergence
          case new_terminated >= state.total_nodes {
            True -> {
              let took = current_time_millis() - state.start_time
              io.println("Converged in " <> int.to_string(took) <> " ms.")
              actor.continue(new_state)
            }
            False -> actor.continue(new_state)
          }
        }
        
        _ -> actor.continue(state)
      }
    }
  }
}

// Simple time function - in real implementation, use proper time library
fn current_time_millis() -> Int {
  // This is a placeholder - use actual time function
  0
}