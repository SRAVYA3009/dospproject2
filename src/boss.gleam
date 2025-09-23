import actor as my_actor
import birl
import gleam/dict
import gleam/erlang/process
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/otp/actor
import gleam/result
import gleam/string
import messages
import gleam/time/timestamp
import topology

pub type BossState {
  BossState(
    total_nodes: Int,
    terminated: Int,
    start_time: Int,
    seen: List(Int),
    convergence_achieved: Bool,
    algorithm: String,
  )
}

// Boss launches actors, wires topology, starts protocol, measures time, collects Terminated signals
pub fn start(num_nodes: Int, topo: String, algorithm: String) {
  let start_time = birl.now() |> birl.to_unix_milli()
  io.println("=== Starting " <> algorithm <> " algorithm ===")
  io.println("Nodes: " <> int.to_string(num_nodes) <> ", Topology: " <> topo)

  // Build neighbor index lists
  let neighbor_indices = topology.build_topology(num_nodes, topo)
  
  let neighbor_map = dict.from_list(neighbor_indices)

  // Debug: Show topology info
  io.println("Topology built:")
  list.each(neighbor_indices, fn(pair) {
    let #(id, neighbors) = pair
    io.println(
      "  Actor "
      <> int.to_string(id)
      <> " has "
      <> int.to_string(list.length(neighbors))
      <> " neighbors: "
      <> string.join(list.map(neighbors, int.to_string), ", "),
    )
  })
  io.println("")
  
  // Start boss actor to coordinate everything
  let assert Ok(boss_started) =
    
    actor.new(BossState(num_nodes, 0, start_time, [], False, algorithm))
    |> actor.on_message(handle_boss_message)
    |> actor.start

  let boss_subject = boss_started.data

  // 1. Create all actors with empty neighbors
  let actors =
    list.range(0, num_nodes - 1)
    |> list.map(fn(i) {
      case algorithm {
        "gossip" -> my_actor.spawn_gossip_actor(i, [], boss_subject)
        _ -> my_actor.spawn_pushsum_actor(i, [], boss_subject)
      }
    })

  // 2. Create actor map for neighbor lookup
  let actor_map =
    list.index_map(actors, fn(subject, i) { #(i, subject) })
    |> dict.from_list()

  // 3. Send neighbors to each actor
  list.range(0, num_nodes - 1)
  |> list.each(fn(i) {
    let neighbor_ids = dict.get(neighbor_map, i) |> result.unwrap([])
    let neighbor_subjects =
      list.filter_map(neighbor_ids, fn(neighbor_id) {
        dict.get(actor_map, neighbor_id)
      })

    case dict.get(actor_map, i) {
      Ok(actor_subject) ->
        process.send(actor_subject, messages.SetNeighbors(neighbor_subjects))
      Error(_) -> Nil
    }
  })

  // 4. Start the protocol with the first actor
  case list.first(actors) {
    Ok(start_subject) -> {
      io.println("Starting protocol...")
      process.send(start_subject, messages.Start)
    }
    Error(_) -> io.println("Error: No actors created")
  }

  // Keep the boss running to monitor progress
  process.sleep(9000)
 
  Nil
}

// Handle messages for boss actor
fn handle_boss_message(
  state: BossState,
  message: messages.Msg,
) -> actor.Next(BossState, messages.Msg) {
  case message {
    messages.WhoAmI(id) -> {
      let new_seen =
        case list.contains(state.seen, id) {
          True -> state.seen
          False -> [id, ..state.seen]
        }

      case state.algorithm {
        "gossip" ->
          io.println(
            "Actor "
            <> int.to_string(id)
            <> " has heard the rumor (total: "
            <> int.to_string(list.length(new_seen))
            <> "/"
            <> int.to_string(state.total_nodes)
            <> ")",
          )
        _ -> io.println("Actor " <> int.to_string(id) <> " started push-sum")
      }

      // 🚨 New convergence check for gossip
      case state.algorithm == "gossip"
        && list.length(new_seen) >= state.total_nodes
        && !state.convergence_achieved {
        True -> {
          let current_time = birl.now() |> birl.to_unix_milli()
          let took = current_time - state.start_time

          io.println("")
          io.println("✅ CONVERGENCE ACHIEVED!")
          io.println("Algorithm: " <> state.algorithm)
          io.println("Total nodes: " <> int.to_string(state.total_nodes))
          io.println("Actors that heard rumor: "
            <> int.to_string(list.length(new_seen))
            <> "/"
            <> int.to_string(state.total_nodes))
          io.println("Time taken: " <> int.to_string(took) <> " ms")
          io.println("")

          actor.continue(BossState(..state,
            seen: new_seen,
            convergence_achieved: True,
          ))
        }
        False -> actor.continue(BossState(..state, seen: new_seen))
      }
    }
    messages.PushSumConverged(id) -> {
  case state.convergence_achieved {
    True -> actor.continue(state) // Already reported
    False -> {
      let current_time = birl.now() |> birl.to_unix_milli()
      let took = current_time - state.start_time

      io.println("")
      io.println("✅ CONVERGENCE ACHIEVED!")
      io.println("Algorithm: " <> state.algorithm)
      io.println("Total nodes: " <> int.to_string(state.total_nodes))
     // io.println("Converged by actor " <> int.to_string(id))
      io.println("Time taken: " <> int.to_string(took) <> " ms")
      io.println("")

      actor.continue(BossState(..state, convergence_achieved: True))
    }
  }
}


    messages.PushSum(s, w) -> {
      let ratio = case w {
        0.0 -> 0.0
        _ -> s /. w
      }
      io.println(
        "Push-sum result received: s="
        <> float.to_string(s)
        <> ", w="
        <> float.to_string(w)
        <> ", ratio="
        <> float.to_string(ratio),
      )
      actor.continue(state)
    }
     
    _ -> actor.continue(state)
  }
}
