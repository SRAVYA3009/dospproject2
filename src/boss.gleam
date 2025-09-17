import gleam/int
import gleam/list
import gleam/io
import gleam/time
import gleam/erlang/process
import messages

// Boss launches actors, wires topology, starts protocol, measures time, collects Terminated signals
pub fn start(num_nodes: Int, topology: String, algorithm: String) {
  // Build neighbor index lists
  let neighbor_indices = topology.build_topology(num_nodes, topology)

  // Spawn actors and keep pid map
  let pid_map = list.range(0, num_nodes - 1)
  |> List.map(fn(i) {
    // create placeholder pids first (we spawn actors with empty neighbor lists and update via message)
    // but easier: spawn actors with neighbor index list translated later
    process.spawn(fn() { // placeholder actor waiting for initialization
      receive {
        _ -> ()
      }
    })
  })

  // Now create real actors with the actual neighbor pids
  pid_map2 =
    0..(num_nodes - 1)
    |> List.map(fn(i) {
      neigh_indices = List.get(neighbor_indices, i) |> Option.with_default([])
      neigh_pids = neigh_indices |> List.map(fn(j) { List.get(pid_map, j) |> Option.with_default(process.self()) })
      if algorithm == "gossip" {
        crate::actor.spawn_gossip_actor(i, neigh_pids, process.self())
      } else {
        crate::actor.spawn_pushsum_actor(i, neigh_pids, process.self())
      }
    })

  // Wait a moment for processes to settle (not required, but stabilizes startup)
  // pick a random start node and tell it to Start
  start_node = 0
  start_pid = List.get(pid_map2, start_node) |> Option.with_default(process.self())

  start_time = time.now_milliseconds()

  // For gossip send the initial rumor message to the start node (or a neighbor)
  if algorithm == "gossip" {
    process.send(start_pid, messages.Start)
  } else {
    process.send(start_pid, messages.Start)
  }

  // Now monitor until all nodes have terminated or until a safe timeout
  monitor_loop(num_nodes, 0, start_time, [])
}

fn monitor_loop(total: Int, terminated: Int, start_time: Int, seen: List(Int)) {
  // If all terminated print time finish
  if terminated >= total {
    took = time.now_milliseconds() - start_time
    io.println("Converged in " ++ Int.to_string(took) ++ " ms.")
  } else {
    receive {
      messages.WhoAmI(id) -> {
        // record that we saw node id hearing/sending first time (optional)
        monitor_loop(total, terminated, start_time, if List.member(seen, id) { seen } else { seen ++ [id] })
      }
      messages.Terminated -> {
        monitor_loop(total, terminated + 1, start_time, seen)
      }
      _ -> {
        monitor_loop(total, terminated, start_time, seen)
      }
    }
  }
}
