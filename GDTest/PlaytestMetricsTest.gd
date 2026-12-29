class_name PlaytestMetricsTest
extends GdUnitTestSuite
## Pins the runtime budget thresholds reported by the UI playtest manifest.

#region Budgets
func test_breaches_reports_each_metric_only_once_over_its_limit() -> void:
	var clean: Dictionary[String, float] = {"orphan_nodes": 0.0, "static_memory_mb": 100.0}
	var orphaned: Dictionary[String, float] = {"orphan_nodes": 1.0, "static_memory_mb": 100.0}
	var heavy: Dictionary[String, float] = {"orphan_nodes": 0.0, "static_memory_mb": 512.1}
	var both: Dictionary[String, float] = {"orphan_nodes": 1.0, "static_memory_mb": 600.0}

	assert_array(PlaytestMetrics.breaches(clean)).is_empty()
	assert_array(PlaytestMetrics.breaches(orphaned)).is_equal(["orphan_nodes"])
	assert_array(PlaytestMetrics.breaches(heavy)).is_equal(["static_memory_mb"])
	assert_array(PlaytestMetrics.breaches(both)).is_equal(["orphan_nodes", "static_memory_mb"])
#endregion
