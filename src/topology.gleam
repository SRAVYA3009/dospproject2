import gleam/int
import gleam/list
import gleam/float

// Build neighbor lists according to topology choices
pub fn build_topology(num_nodes: Int, topology: String) -> List(List(Int)) {
  case topology {
    "full" -> full_topology(num_nodes)
    "line" -> line_topology(num_nodes)
    "3D" -> grid3d_topology(num_nodes)
    "imp3D" -> imp3d_topology(num_nodes)
    _ -> full_topology(num_nodes)
  }
}

// Full: everyone connected to everyone except self
fn full_topology(n: Int) -> List(List(Int)) {
  list.range(0, n - 1)
  |> list.map(fn(i) {
    list.range(0, n - 1)
    |> list.filter(fn(j) { i != j })
    |> list.map(fn(x) { x })
  })
}

// Line: each node neighbors left and right if exist
pub fn line_topology(n: Int) -> List(List(Int)) {
  list.range(0, n - 1)
  |> list.map(fn(i) {
    let left =
      case i > 0 {
        True -> [i - 1]
        False -> []
      }

    let right =
      case i < n - 1 {
        True -> [i + 1]
        False -> []
      }

    list.append(left, right)   // This gives List(Int)
  })
}
// 3D grid: round up to a cube
fn grid3d_topology(n: Int) -> List(List(Int)) {
  // compute cube side
  let side = ceil_cuberoot(n)
  let idxs = list.range(0, n - 1)
  idxs |> list.map(fn(i) { grid3d_neighbors(i, side, n) })
}

fn grid3d_neighbors(i: Int, side: Int, n: Int) -> List(Int) {
  // convert index to (x,y,z)
  let x = i % side
  let y = {i / side} % side
  let z = i / {side * side}
  let neighbors = []

  let add_if_valid = fn(nx, ny, nz, acc) {
    let valid =
  nx >= 0 && ny >= 0 && nz >= 0 &&
  nx < side && ny < side && nz < side

case valid {
  True -> {
    let idx = nx + ny * side + nz * side * side
    case idx < n {
      True -> list.append(acc, [idx])
      False -> acc
    }
  }
  False -> acc
}
  }

  let neighbors = add_if_valid(x - 1, y, z, neighbors)
  let neighbors = add_if_valid(x + 1, y, z, neighbors)
  let neighbors = add_if_valid(x, y - 1, z, neighbors)
  let neighbors = add_if_valid(x, y + 1, z, neighbors)
  let neighbors = add_if_valid(x, y, z - 1, neighbors)
  let neighbors = add_if_valid(x, y, z + 1, neighbors)
  neighbors
}

// Imperfect 3D: grid neighbors + one random extra neighbor
pub fn imp3d_topology(n: Int) -> List(List(Int)) {
  let base = grid3d_topology(n)

  base
  |> list.index_map(fn(neigh,idx) {
    // pick a deterministic "extra" neighbor different from i
    let extra = {idx + 1} % n
    list.append(neigh, {[extra]})
  })
}

// helper: integer ceiling cube root
fn ceil_cuberoot(n: Int) -> Int {
  let float_n = int.to_float(n)
  let cr_result = float.power(float_n, 1.0 /. 3.0)

  let cr_i =
    case cr_result {
      Ok(value) -> float.round(value) // convert float -> int
      Error(_) -> 1
    }

  case cr_i * cr_i * cr_i >= n {
    True -> cr_i
    False -> cr_i + 1
  }
}

