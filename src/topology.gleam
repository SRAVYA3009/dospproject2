import gleam/int
import gleam/list
import gleam/float

// Build neighbor lists according to topology choices
pub fn build_topology(num_nodes: Int, topology: String) -> List(#(Int, List(Int))) {
  case topology {
    "full" -> full_topology(num_nodes)
    "line" -> line_topology(num_nodes)
    "3D" -> grid3d_topology(num_nodes)
    "imp3D" -> imp3d_topology(num_nodes)
    _ -> full_topology(num_nodes)
  }
}

// Full: everyone connected to everyone except self
fn full_topology(n: Int) -> List(#(Int, List(Int))) {
  list.range(0, n - 1)
  |> list.map(fn(i) {
    let neighbors = list.range(0, n - 1)
    |> list.filter(fn(j) { i != j })
    #(i, neighbors)
  })
}

// Line: each node neighbors left and right if exist
fn line_topology(n: Int) -> List(#(Int, List(Int))) {
  list.range(0, n - 1)
  |> list.map(fn(i) {
    let left = case i > 0 {
      True -> [i - 1]
      False -> []
    }
    let right = case i < n - 1 {
      True -> [i + 1]
      False -> []
    }
    let neighbors = list.append(left, right)
    #(i, neighbors)
  })
}

// 3D grid: round up to a cube
fn grid3d_topology(n: Int) -> List(#(Int, List(Int))) {
  let side = ceil_cuberoot(n)
  list.range(0, n - 1)
  |> list.map(fn(i) {
    #(i, grid3d_neighbors(i, side, n))
  })
}

fn grid3d_neighbors(i: Int, side: Int, n: Int) -> List(Int) {
  let x = i % side
  let y = i / side % side
  let z = i / {side * side}
  
  let add_if_valid = fn(nx, ny, nz, acc) {
    let valid = nx >= 0 && ny >= 0 && nz >= 0 && 
                nx < side && ny < side && nz < side
    
    case valid {
      True -> {
        let idx = nx + ny * side + nz * side * side
        case idx < n && idx != i {
          True -> [idx, ..acc]
          False -> acc
        }
      }
      False -> acc
    }
  }
  
  []
  |> add_if_valid(x - 1, y, z, _)
  |> add_if_valid(x + 1, y, z, _)
  |> add_if_valid(x, y - 1, z, _)
  |> add_if_valid(x, y + 1, z, _)
  |> add_if_valid(x, y, z - 1, _)
  |> add_if_valid(x, y, z + 1, _)
}

// Imperfect 3D: grid neighbors + one random extra neighbor
fn imp3d_topology(n: Int) -> List(#(Int, List(Int))) {
  let base = grid3d_topology(n)
  
  base
  |> list.map(fn(pair) {
    let #(i, neighbors) = pair
    // Add a deterministic "random" extra neighbor
    let extra = case i + 1 < n {
      True -> i + 1
      False -> 0
    }
    let new_neighbors = case list.contains(neighbors, extra) {
      True -> neighbors
      False -> [extra, ..neighbors]
    }
    #(i, new_neighbors)
  })
}

// Helper: integer ceiling cube root
fn ceil_cuberoot(n: Int) -> Int {
  let float_n = int.to_float(n)
  let cr_result = float.power(float_n, 1.0 /. 3.0)
  
  let cr_i = case cr_result {
    Ok(value) -> float.round(value)
    Error(_) -> 1
  }
  
  case cr_i * cr_i * cr_i >= n {
    True -> cr_i
    False -> cr_i + 1
  }
}