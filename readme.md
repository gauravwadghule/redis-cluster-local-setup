## Local Redis multi-instance and cluster setup

This project lets you quickly spin up multiple local Redis instances and create a Redis Cluster on your machine for experimentation.

By default, the script:
- **Starts Redis instances on ports 6001–6008**
- **Uses `redis.conf` from this folder as the base template**
- **Installs Redis 8.0.0 locally if `redis-server` is not already available**

You can also pass a custom list of ports to the script.

---

## 1. Prerequisites

- **OS**: macOS (script uses `bash` and `sed -i ''` syntax)
- **Tools**:
  - **curl**
  - **make** and a C compiler (for building Redis from source if not installed globally)

---

## 2. Start local Redis instances

### 2.1 Using default ports (6001–6008)

From the project root:

```bash
./setup-redis.sh
```

This will:
- **Create instance folders**: `redis6001`, `redis6002`, ..., `redis6008`
- **Create data folders** inside each: `redis6001/data-6001`, etc.
- **Generate per-instance configs**: `redis6001/redis6001.conf`, etc., based on the root `redis.conf`
- **Start Redis instances** with `daemonize yes`

### 2.2 Using custom ports

You can override the ports list by passing them as arguments:

```bash
./setup-redis.sh 5001 5002 5003 5004 5005 5006
```

This will create `redis5001`, `redis5002`, etc., and start instances on those ports.

---

## 3. Stopping and starting individual instances manually

### 3.1 Stop Redis instances

- **Stop a single instance**:

```bash
redis-cli -p 6001 shutdown
```

- **Stop multiple default instances**:

```bash
redis-cli -p 6001 shutdown
redis-cli -p 6002 shutdown
redis-cli -p 6003 shutdown
redis-cli -p 6004 shutdown
redis-cli -p 6005 shutdown
redis-cli -p 6006 shutdown
redis-cli -p 6007 shutdown
redis-cli -p 6008 shutdown
```

### 3.2 Start a specific instance manually

Example (for port 6001):

```bash
redis-server ./redis6001/redis6001.conf
```

Adjust the port and folder name if you used custom ports.

---

## 4. Redis Cluster basics with local nodes

Below examples assume three masters on **6001, 6002, 6003** and additional ports used as needed (e.g. 6004+).
If you used different ports, replace them accordingly.

### 4.1 Create a cluster with no replicas

Create a cluster with 3 masters (no replicas yet):

```bash
redis-cli --cluster create \
  127.0.0.1:6001 \
  127.0.0.1:6002 \
  127.0.0.1:6003 \
  --cluster-replicas 0
```

Follow the interactive prompts (`yes` when asked to create the cluster).

### 4.2 Add a new node / shard (new master)

Suppose you already have a cluster on 6001, 6002, 6003 and you started another instance on 6004 (via `setup-redis.sh` or manually).

- **Add 6004 as a new master node** (attach it to the existing cluster):

```bash
redis-cli --cluster add-node 127.0.0.1:6004 127.0.0.1:6001
```

- **Reshard slots to move some slots to the new master**:

```bash
redis-cli --cluster reshard 127.0.0.1:6001
```

The command will ask you:
- **How many slots** to move (e.g. `4096`)
- **Source node IDs** (you can use `all` to balance from all masters)
- **Target node ID** (the ID of the new master, e.g. the one running on port 6004)

You can get node IDs with:

```bash
redis-cli -p 6001 cluster nodes
```

---

## 5. Add a replica (slave) for a given master

Assume:
- You have a running master on **6001**
- You started a new instance on **6008** (again via `setup-redis.sh` or manually)
- You know the **master node ID** (get it via `redis-cli -p 6001 cluster nodes`)

Make 6008 a replica of that master:

```bash
redis-cli --cluster add-node 127.0.0.1:6008 127.0.0.1:6001 \
  --cluster-slave \
  --cluster-master-id <MASTER_NODE_ID>
```

Replace **`<MASTER_NODE_ID>`** with the actual master’s node ID.

---

## 6. Resharding and removing a node from the cluster

When you want to **remove a master node**, you must first move (reshard) its hash slots to other masters, then delete the node.

### 6.1 Reshard slots away from a node

Example: you want to remove the master running on **6003**.

1. **Find node IDs**:

```bash
redis-cli -p 6001 cluster nodes
```

Identify:
- **Node to remove**: `<SOURCE_NODE_ID>`
- **Target node(s)**: `<TARGET_NODE_ID_1>`, `<TARGET_NODE_ID_2>`, etc.

2. **Use the interactive resharding tool**:

```bash
redis-cli --cluster reshard 127.0.0.1:6001
```

You will be asked:
- **How many slots**: e.g. `4096` or however many you want to move
- **Target node ID**: e.g. `<TARGET_NODE_ID_1>`
- **Source node IDs**: the node you are draining, e.g. `<SOURCE_NODE_ID>` (or `all` with filters)

Repeat as needed until the node you want to remove has **0 slots**.

### 6.2 Remove the node from the cluster

Once the node has no slots:

```bash
redis-cli --cluster del-node 127.0.0.1:6001 <SOURCE_NODE_ID>
```

Where:
- **`127.0.0.1:6001`** is any node still in the cluster (commonly the first master)
- **`<SOURCE_NODE_ID>`** is the ID of the node you are removing

After removal, you can safely **shut down** that Redis process:

```bash
redis-cli -p <PORT_OF_REMOVED_NODE> shutdown
```

---

## 7. Notes and tips

- **Config template**: All instances are based on the root `redis.conf` in this folder. Any changes there will be reflected in new instances created by `setup-redis.sh`.
- **Data and dumps**: Generated data directories and common dump files are ignored by git via `.gitignore`.
- **Cleaning up**: You can delete specific instance folders (e.g. `redis6004/`) after shutting those Redis processes down.*** End Patch*** End Patch`)) */
