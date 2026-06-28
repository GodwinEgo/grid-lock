extends Node2D

func _ready():
	var canvas = CanvasLayer.new()
	add_child(canvas)

	var bg = ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.18, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	# Decorative grid lines
	for row in range(10):
		var line = ColorRect.new()
		line.size = Vector2(1280, 1)
		line.color = Color(1, 1, 1, 0.04)
		line.position = Vector2(0, row * 72)
		canvas.add_child(line)
	for col in range(18):
		var line = ColorRect.new()
		line.size = Vector2(1, 720)
		line.color = Color(1, 1, 1, 0.04)
		line.position = Vector2(col * 72, 0)
		canvas.add_child(line)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(center)

	var vbox = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(340, 0)
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var title = Label.new()
	title.text = "GRID LOCK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.4, 0.8, 1.0))
	vbox.add_child(title)

	var sub = Label.new()
	sub.text = "A Puzzle Game"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.6, 0.7, 0.9))
	vbox.add_child(sub)

	var gap = Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(gap)

	var play_btn = Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(260, 54)
	play_btn.add_theme_font_size_override("font_size", 24)
	play_btn.pressed.connect(_on_play)
	vbox.add_child(play_btn)

	var gap2 = Control.new()
	gap2.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(gap2)

	var quit_btn = Button.new()
	quit_btn.text = "QUIT"
	quit_btn.custom_minimum_size = Vector2(260, 46)
	quit_btn.add_theme_font_size_override("font_size", 20)
	quit_btn.pressed.connect(func(): get_tree().quit())
	vbox.add_child(quit_btn)

	# Instructions at bottom
	var inst_layer = CanvasLayer.new()
	inst_layer.layer = 2
	add_child(inst_layer)

	var inst = Label.new()
	inst.text = "Arrow Keys to move  |  Z to undo  |  R to restart  |  Push boxes onto targets"
	inst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inst.add_theme_font_size_override("font_size", 15)
	inst.add_theme_color_override("font_color", Color(0.5, 0.6, 0.8))
	inst.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	inst.offset_top = -40
	inst.offset_bottom = -10
	inst_layer.add_child(inst)

func _on_play():
	get_tree().change_scene_to_file("res://scenes/game.tscn")
