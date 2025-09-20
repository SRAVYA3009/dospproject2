import gleam/int
import gleam/io
import gleam/string
import gleam/list
import boss

pub fn main() {
  let args = get_args()
  
  case args {
    [_, num_nodes_s, topology, algorithm] -> {
      let num_nodes = case int.parse(num_nodes_s) {
        Ok(n) -> n
        Error(_) -> 100
      }
      
      let msg = "Starting: " <> int.to_string(num_nodes) <>
                " nodes, topology: " <> topology <>
                ", algorithm: " <> algorithm
      
      io.println(msg)
      boss.start(num_nodes, topology, algorithm)
    }
    _ -> {
      io.println("Usage: project2 <numNodes> <topology: full|3D|line|imp3D> <algorithm: gossip|push-sum>")
    }
  }
}

// Placeholder for command line arguments - replace with actual implementation
fn get_args() -> List(String) {
  ["project2", "10", "full", "gossip"]
}