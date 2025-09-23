import argv
import boss
import gleam/erlang/process
import gleam/int
import gleam/io
import gleam/list
import gleam/string

pub fn main() {
  // Get command line arguments
  let args = argv.load().arguments
  case args {
    [num_nodes_s, topology, algorithm] -> {
      // Parse and validate number of nodes
      let num_nodes = case int.parse(num_nodes_s) {
        Ok(n) -> {
          case n > 0 {
            True -> n
            False -> {
              io.println("Error: Number of nodes must be positive")
              halt_with_usage()
              0
              // This won't be reached due to panic, but satisfies type checker
            }
          }
        }
        Error(_) -> {
          io.println("Error: Invalid number format for nodes")
          halt_with_usage()
          0
          // This won't be reached due to panic, but satisfies type checker
        }
      }

      // Validate topology
      let valid_topology = case topology {
        "full" | "3D" | "line" | "imp3D" -> topology
        _ -> {
          io.println("Error: Invalid topology '" <> topology <> "'")
          halt_with_usage()
          "full"
          // This won't be reached due to panic, but satisfies type checker
        }
      }

      // Validate algorithm
      let valid_algorithm = case algorithm {
        "gossip" | "push-sum" -> algorithm
        _ -> {
          io.println("Error: Invalid algorithm '" <> algorithm <> "'")
          halt_with_usage()
          "gossip"
          // This won't be reached due to panic, but satisfies type checker
        }
      }

      // Print configuration
      io.println("")
      io.println("Configuration:")
      io.println("- Nodes: " <> int.to_string(num_nodes))
      io.println("- Topology: " <> valid_topology)
      io.println("- Algorithm: " <> valid_algorithm)
      io.println("")

      // Call the boss to start the simulation
      boss.start(num_nodes, valid_topology, valid_algorithm)
    }
    _ -> {
      halt_with_usage()
    }
  }
}

// Print usage and halt
fn halt_with_usage() -> Nil {
}