import gleam/int
import gleam/list
import gleam/float

// Generate topology configurations for different network structures
pub fn build_topology(node_count: Int, topology_type: String) -> List(#(Int, List(Int))) {
  case topology_type {
    "full" -> create_full_network(node_count)
    "line" -> create_linear_chain(node_count)
    "3D" -> create_grid_3d(node_count)
    "imp3D" -> create_enhanced_grid_3d(node_count)
    _ -> create_full_network(node_count) // Default fallback
  }
}

// Full network: complete connectivity (every node connects to every other)
fn create_full_network(n: Int) -> List(#(Int, List(Int))) {
  list.range(0, n - 1)
  |> list.map(fn(node_idx) {
    let connections = list.range(0, n - 1)
    |> list.filter(fn(other_idx) { node_idx != other_idx })
    #(node_idx, connections)
  })
}

// Linear chain: sequential connectivity (each node connects to adjacent nodes)
fn create_linear_chain(n: Int) -> List(#(Int, List(Int))) {
  list.range(0, n - 1)
  |> list.map(fn(node_idx) {
    let left_neighbor = case node_idx > 0 {
      True -> [node_idx - 1]
      False -> []
    }
    let right_neighbor = case node_idx < n - 1 {
      True -> [node_idx + 1]
      False -> []
    }
    let connections = list.append(left_neighbor, right_neighbor)
    #(node_idx, connections)
  })
}

// 3D grid: cubic lattice structure
fn create_grid_3d(n: Int) -> List(#(Int, List(Int))) {
  let grid_dimension = calculate_cube_root(n)
  list.range(0, n - 1)
  |> list.map(fn(node_idx) {
    #(node_idx, find_grid_3d_neighbors(node_idx, grid_dimension, n))
  })
}

// Calculate neighbors in 3D grid structure
fn find_grid_3d_neighbors(node_idx: Int, dimension: Int, total_nodes: Int) -> List(Int) {
  let x_coord = node_idx % dimension
  let y_coord = node_idx / dimension % dimension
  let z_coord = node_idx / {dimension * dimension}
  
  let validate_and_add = fn(nx, ny, nz, accumulator) {
    let coordinates_valid = nx >= 0 && ny >= 0 && nz >= 0 && 
                           nx < dimension && ny < dimension && nz < dimension
    
    case coordinates_valid {
      True -> {
        let neighbor_idx = nx + ny * dimension + nz * dimension * dimension
        case neighbor_idx < total_nodes && neighbor_idx != node_idx {
          True -> [neighbor_idx, ..accumulator]
          False -> accumulator
        }
      }
      False -> accumulator
    }
  }
  
  // Check all 6 directions in 3D space
  []
  |> validate_and_add(x_coord - 1, y_coord, z_coord, _) // Left
  |> validate_and_add(x_coord + 1, y_coord, z_coord, _) // Right
  |> validate_and_add(x_coord, y_coord - 1, z_coord, _) // Back
  |> validate_and_add(x_coord, y_coord + 1, z_coord, _) // Front
  |> validate_and_add(x_coord, y_coord, z_coord - 1, _) // Down
  |> validate_and_add(x_coord, y_coord, z_coord + 1, _) // Up
}

// Enhanced 3D grid: regular grid plus additional random connections
fn create_enhanced_grid_3d(n: Int) -> List(#(Int, List(Int))) {
  let base_topology = create_grid_3d(n)
  
  base_topology
  |> list.map(fn(topology_entry) {
    let #(node_idx, existing_connections) = topology_entry
    // Add one additional connection using deterministic "random" selection
    let additional_neighbor = case node_idx + 7 < n { // Use offset for variety
      True -> node_idx + 7
      False -> {node_idx * 3} % n // Alternative calculation
    }
    
    let enhanced_connections = case additional_neighbor == node_idx || list.contains(existing_connections, additional_neighbor) {
      True -> existing_connections // Skip if it's self or already connected
      False -> [additional_neighbor, ..existing_connections]
    }
    #(node_idx, enhanced_connections)
  })
}

// Calculate integer cube root (largest integer whose cube ≤ n)
fn calculate_cube_root(n: Int) -> Int {
  let float_value = int.to_float(n)
  let cube_root_result = float.power(float_value, 1.0 /. 3.0)
  
  let rounded_result = case cube_root_result {
    Ok(value) -> float.round(value)
    Error(_) -> 1 // Fallback for edge cases
  }
  
  // Ensure the result accommodates all nodes
  case rounded_result * rounded_result * rounded_result >= n {
    True -> rounded_result
    False -> rounded_result + 1
  }
}