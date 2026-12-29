class_name PlaytestMetrics
extends RefCounted
## Runtime budget sampling shared by the UI playtest runner.

#region Constants
const MAX_ORPHAN_NODES: int = 0
const MAX_STATIC_MEMORY_MB: float = 512.0
const BYTES_PER_MB: float = 1048576.0
#endregion


#region Public Methods
## Samples orphan-node, node-count and static-memory runtime metrics.
static func sample() -> Dictionary[String, float]:
	var static_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / BYTES_PER_MB
	var orphans: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	return {
		"orphan_nodes": orphans,
		"node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"static_memory_mb": static_mb,
	}


## Returns the budget keys whose sampled metric exceeds its limit.
static func breaches(metrics: Dictionary[String, float]) -> Array[String]:
	var found: Array[String] = []
	if metrics.get("orphan_nodes", 0.0) > float(MAX_ORPHAN_NODES):
		found.append("orphan_nodes")
	if metrics.get("static_memory_mb", 0.0) > MAX_STATIC_MEMORY_MB:
		found.append("static_memory_mb")
	return found
#endregion
