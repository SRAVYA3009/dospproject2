import gleam/erlang/process
import gleam/int
import messages

// Spawn a gossip actor using basic process
pub fn spawn_gossip_actor(
  id: Int,
  neighbor_subjects: List(process.Subject(messages.Msg)),
  boss: process.Subject(messages.Msg),
) -> process.Subject(messages.Msg) {
  let subject = process.new_subject()
  process.spawn(fn() {
   pushsum_loop(id, neighbor_subjects, boss, int.to_float(id), 1.0, 0, 0.0, subject)
  })
  subject
}

// Gossip actor main loop
fn gossip_loop(
  id: Int,
  neighbors: List(process.Subject(messages.Msg)),
  boss: process.Subject(messages.Msg),
  heard: Int,
  stopped: Bool,
  self: process.Subject(messages.Msg),
) -> Nil {
  case stopped {
    True -> Nil
    False -> {
      case process.receive(self, 1000) {
        Ok(message) -> {
          case message {
            messages.Gossip(rumor) -> {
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
                  case neighbors {
                    [first, ..] -> process.send(first, messages.Gossip(rumor))
                    [] -> Nil
                  }
                }
                False -> Nil
              }
              
              // Termination condition
              case new_heard {
                x if x == threshold + 1 -> {
                  process.send(boss, messages.Terminated)
                  gossip_loop(id, neighbors, boss, new_heard, True, self)
                }
                _ -> gossip_loop(id, neighbors, boss, new_heard, stopped, self)
              }
            }
            
            messages.Start -> {
              case neighbors {
                [first, ..] -> process.send(first, messages.Gossip("rumor"))
                [] -> Nil
              }
              gossip_loop(id, neighbors, boss, heard, stopped, self)
            }
            
            _ -> gossip_loop(id, neighbors, boss, heard, stopped, self)
          }
        }
        Error(_) -> gossip_loop(id, neighbors, boss, heard, stopped, self)
      }
    }
  }
}

// Spawn a push-sum actor using basic process
pub fn spawn_pushsum_actor(
  id: Int,
  neighbor_subjects: List(process.Subject(messages.Msg)),
  boss: process.Subject(messages.Msg),
) -> process.Subject(messages.Msg) {
  let subject = process.new_subject()
  process.spawn(fn() {
    gossip_loop(id, neighbor_subjects, boss, 0, False, subject)})
  subject
}

// Push-sum actor main loop
fn pushsum_loop(
  id: Int,
  neighbors: List(process.Subject(messages.Msg)),
  boss: process.Subject(messages.Msg),
  s: Float,
  w: Float,
  stable_rounds: Int,
  prev_ratio: Float,
  self: process.Subject(messages.Msg),
) -> Nil {
  case process.receive(self, 1000) {
    Ok(message) -> {
      case message {
        messages.PushSum(s2, w2) -> {
          let new_s = s +. s2
          let new_w = w +. w2
          let ratio = new_s /. new_w
          let diff = case prev_ratio {
            0.0 -> 1.0
            _ -> {
              let d = ratio -. prev_ratio
              case d >=. 0.0 {
                True -> d
                False -> 0.0 -. d
              }
            }
          }
          
          let next_stable = case diff <. 1.0e-10 {
            True -> stable_rounds + 1
            False -> 0
          }
          
          case next_stable >= 3 {
            True -> {
              process.send(boss, messages.Terminated)
              Nil
            }
            False -> {
              let half_s = new_s /. 2.0
              let half_w = new_w /. 2.0
              case neighbors {
                [first, ..] -> process.send(first, messages.PushSum(half_s, half_w))
                [] -> Nil
              }
              pushsum_loop(id, neighbors, boss, half_s, half_w, next_stable, ratio, self)
            }
          }
        }
        
        messages.Start -> {
          let half_s = s /. 2.0
          let half_w = w /. 2.0
          case neighbors {
            [first, ..] -> process.send(first, messages.PushSum(half_s, half_w))
            [] -> Nil
          }
          pushsum_loop(id, neighbors, boss, half_s, half_w, stable_rounds, prev_ratio, self)
        }
        
        _ -> pushsum_loop(id, neighbors, boss, s, w, stable_rounds, prev_ratio, self)
      }
    }
    Error(_) -> pushsum_loop(id, neighbors, boss, s, w, stable_rounds, prev_ratio, self)
  }
}