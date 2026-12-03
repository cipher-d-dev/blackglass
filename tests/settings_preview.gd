extends SceneTree
## Renders the settings panel for a visual check (write-movie).


func _init() -> void:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child.call_deferred(c)
	c.add_child.call_deferred(SettingsPanel.new())
