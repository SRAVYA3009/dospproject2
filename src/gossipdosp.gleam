import gleam/int
import gleam/io

pub fn main() {
 let  args = argv()

  case args {
    [_prog, num_nodes_s, topology, algorithm] -> {
      let num_nodes = String.to_int(num_nodes_s) |> Option.with_default(100)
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
