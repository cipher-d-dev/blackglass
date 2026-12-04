extends SceneTree
## The share card text: run facts, WhatsApp bold, the download link.

func _initialize() -> void:
	var fails := 0
	var t := ResultsScreen.share_text("DISTRICT 04  ·  HARBOR", 72.4, "S", 5, 5, 7, true)
	print(t)
	for want in ["*HALCYON*", "District 04 · HARBOR", "*01:12.40*", "*S rank*", "new personal best", "5/5 shards", "7 tricks", ResultsScreen.SHARE_LINK]:
		if not t.contains(want):
			print("FAIL: missing '%s'" % want); fails += 1
	var t2 := ResultsScreen.share_text("DISTRICT 01", 50.0, "B", 0, 0, 1, false)
	if t2.contains("shards") or t2.contains("personal best") or not t2.contains("1 trick\\n") and not t2.contains("1 trick"):
		print("FAIL: optional parts"); fails += 1
	print("%d passed, %d failed" % [2 - mini(fails, 2), fails])
	quit(1 if fails > 0 else 0)
