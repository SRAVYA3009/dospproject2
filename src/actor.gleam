import gleam/erlang/process
import gleam/list
import gleam/int
import messages
import gossipdosp

// Spawn a gossip actor
pub fn spawn_gossip_actor(
  id: Int,
  neighbor_pids: List(process.Pid),
  boss: process.Pid,
) -> process.Pid {
  process.spawn(fn() { loop_gossip(id, neighbor_pids, boss, 0, False) })
}

// Gossip loop
fn loop_gossip(
  id: Int,
  neighbors: List(process.Pid),
  boss: process.Pid,
  heard: Int,
  stopped: Bool,
) {
  receive {
    messages.Gossip(rumor) {
      let new_heard = heard + 1

      // If this is the first time, notify boss
      case new_heard {
        1 -> process.send(boss, messages.WhoAmI(id))
        _ -> Nil
      }

      let threshold = 10

      // Continue gossiping while under threshold
      case new_heard <= threshold {
        True -> {
          let target = pick_random_neighbor(neighbors)
          process.send(target, messages.Gossip(rumor))
        }
        False -> Nil
      }

      // Termination condition
      case new_heard {
        x if x == threshold + 1 -> {
          process.send(boss, messages.Terminated)
          loop_gossip(id, neighbors, boss, new_heard, True)
        }
        _ -> loop_gossip(id, neighbors, boss, new_heard, stopped)
      }
    }

    messages.Start {
      let target = pick_random_neighbor(neighbors)
      process.send(target, messages.Gossip("rumor"))
      loop_gossip(id, neighbors, boss, heard, stopped)
    } {
      loop_gossip(id, neighbors, boss, heard, stopped)
    }
  }
}

// Spawn a push-sum actor
pub fn spawn_pushsum_actor(
  id: Int,
  neighbor_pids: List(process.Pid),
  boss: process.Pid,
) -> process.Pid {
  process.spawn(fn() { loop_pushsum(id, neighbor_pids, boss, int.to_float(id), 1.0, 0, 0.0) })
}

// Push-sum loop
fn loop_pushsum(
  id: Int,
  neighbors: List(process.Pid),
  boss: process.Pid,
  s: Float,
  w: Float,
  stable_rounds: Int,
  prev_ratio: Float,
) {
  receive {
    messages.PushSum(s2, w2) {
      let new_s = s +. s2
      let new_w = w +. w2
      let ratio = new_s /. new_w
      let diff = float.abs(ratio -. prev_ratio)

      let next_stable =
        case diff <. 1.0e-10 {
          True -> stable_rounds + 1
          False -> 0
        }

      case next_stable >= 3 {
        True -> process.send(boss, messages.Terminated)
        False -> {
          let half_s = new_s /. 2.0
          let half_w = new_w /. 2.0
          let target = pick_random_neighbor(neighbors)
          process.send(target, messages.PushSum(half_s, half_w))
          loop_pushsum(id, neighbors, boss, half_s, half_w, next_stable, ratio)
        }
      }
    }

    messages.Start {
      let half_s = s /. 2.0
      let half_w = w /. 2.0
      let target = pick_random_neighbor(neighbors)
      process.send(target, messages.PushSum(half_s, half_w))
      loop_pushsum(id, neighbors, boss, half_s, half_w, stable_rounds, prev_ratio)
    }
    {
      loop_pushsum(id, neighbors, boss, s, w, stable_rounds, prev_ratio)
    }
  }
}

// Pick random neighbor (placeholder)
fn pick_random_neighbor(neighbors: List(process.Pid)) -> process.Pid {
  list.first(neighbors) |> result.unwrap(Nil)
}
