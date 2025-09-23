import matplotlib.pyplot as plt

# Data
nodes_gossip = [100, 200, 300, 400, 500, 1000]
gossip_full = [127, 171, 347, 526, 754, 3153]
gossip_imp3d = [78, 140, 151, 187, 242, 411]
gossip_3d = [85, 133, 136, 223, 256, 471]
gossip_line = [112, 158, 191, 179, 289, 346]

nodes_pushsum = [100, 200, 300, 400, 500, 600]
pushsum_full = [177, 647, 1637, 2827, 5129, 6396]
pushsum_imp3d = [92, 211, 412, 565, 698, 1058]
pushsum_3d = [93, 192, 294, 466, 673, 875]
pushsum_line = [120, 289, 817, 1549, 3507, 6251]

# --- Gossip Plot ---
plt.figure(figsize=(10, 6))
plt.plot(nodes_gossip, gossip_full, marker='o', label="Full")
plt.plot(nodes_gossip, gossip_imp3d, marker='s', label="Imp 3D")
plt.plot(nodes_gossip, gossip_3d, marker='^', label="3D")
plt.plot(nodes_gossip, gossip_line, marker='d', label="Line")
plt.title("Convergence Time vs Network Size (Gossip)")
plt.xlabel("Number of Nodes")
plt.ylabel("Convergence Time")
plt.legend()
plt.grid(True)
plt.tight_layout()
plt.savefig("gossip_convergence.jpg", dpi=300)  # Save as JPG
plt.show()

# --- Push-Sum Plot ---
plt.figure(figsize=(10, 6))
plt.plot(nodes_pushsum, pushsum_full, marker='o', label="Full")
plt.plot(nodes_pushsum, pushsum_imp3d, marker='s', label="Imp 3D")
plt.plot(nodes_pushsum, pushsum_3d, marker='^', label="3D")
plt.plot(nodes_pushsum, pushsum_line, marker='d', label="Line")
plt.title("Convergence Time vs Network Size (Push-Sum)")
plt.xlabel("Number of Nodes")
plt.ylabel("Convergence Time")
plt.legend()
plt.grid(True)
plt.tight_layout()
plt.savefig("pushsum_convergence.jpg", dpi=300)  # Save as JPG
plt.show()
