extends Node2D

const CELL = 80  # pixels per grid cell

# Cell types
const EMPTY  = 0
const WALL   = 1
const FLOOR  = 2
const TARGET = 3

# Entity types
const ENT_NONE         = 0
const ENT_PLAYER       = 1
const ENT_BOX          = 2
const ENT_BOX_ON_TARGET = 3

# ---------------------------------------------------------------------------
# Levels
# Legend:
#   '#' = wall      '.' = floor     'P' = player start
#   '@' = box       'X' = target    '*' = box already on target
# ---------------------------------------------------------------------------
# Level 1 – Tutorial (1 box, 1 target)
# Solution: RIGHT  (push box onto target)
#
# Level 2 – (1 box, 1 target)
# Solution: UP UP  (push box up to target)
#
# Level 3 – (2 boxes, 2 targets)
# Player col3 row5. Boxes: (2,4) and (4,4). Targets: (2,2) and (4,2).
# Solution:
#   LEFT LEFT      → player(1,5)   – move beside col2
#   RIGHT          → player(2,5)   – line up under box1
#   UP             → player(2,4), box1→(2,3)
#   UP             → player(2,3), box1→(2,2) ✓
#   RIGHT RIGHT    → player(4,3)
#   DOWN DOWN      → player(4,5)
#   UP             → player(4,4), box2→(4,3)
#   UP             → player(4,3), box2→(4,2) ✓
#
# Level 4 – (2 boxes, 2 targets)
# Boxes: (2,3) and (5,4). Targets: (2,2) and (4,2).
# Player at (4,5).
# Solution:
#   LEFT LEFT       → player(2,5)
#   UP              → player(2,4), box1→(2,3)  wait box is at (2,3)!
#   UP              → player(2,4)... NO, box at (2,3) pushes to (2,2) ✓
#                     player(2,4)→box(2,3)→(2,2). Wait: push means player moves to (2,3).
#   Actually: player at (2,5). UP → player moves to (2,4), box at (2,3) moves to (2,2). ✓
#   Now player(2,4).
#   RIGHT RIGHT RIGHT → player(5,4)... box2 is at (5,4)! blocked.
#   RIGHT RIGHT      → player(4,4)
#   DOWN             → player(4,5)
#   RIGHT            → player(5,5)
#   UP               → player(5,4), box2→(5,3)
#   LEFT             → player(4,4)... no, need to get to right of box2 at (5,3).
#   RIGHT            → player(6,4)... wait map is 8 wide (0..7), col6 is '#'? No, col7='#', col6='.'
#   From player(5,5): UP = player(5,4), box2(5,3). Now player at (5,4).
#   Need to push box2 left from (5,3) to (4,3) to (4,2).
#   Get to right of box2: player needs to be at (6,3).
#   From (5,4): RIGHT→(6,4). UP→(6,3). LEFT→player(5,3), box2→(4,3).
#   Now need to push box2 up: get below it at (4,4).
#   From (5,3): DOWN→(5,4). LEFT→(4,4). UP→player(4,3), box2→(4,2) ✓
#
# Level 5 – (3 boxes, 3 targets)
# Boxes: (2,4),(4,4),(6,4). Targets: (2,2),(4,2),(6,2). Player: (4,5).
# Solution per-box – push each straight up twice:
#   Box1: LEFT LEFT→(2,5). UP→box1(2,3),player(2,4). UP→box1(2,2)✓,player(2,3).
#   Box2: RIGHT RIGHT→(4,3). DOWN DOWN→(4,5). UP→box2(4,3),player(4,4). UP→box2(4,2)✓,player(4,3).
#   Box3: RIGHT RIGHT→(6,3). DOWN DOWN→(6,5). UP→box3(6,3),player(6,4). UP→box3(6,2)✓,player(6,3).

var levels: Array = [
	# Level 1 – Tutorial
	["######",
	 "#....#",
	 "#.P@X#",
	 "#....#",
	 "######"],
	# Level 2
	["#######",
	 "#.....#",
	 "#..X..#",
	 "#..@..#",
	 "#..P..#",
	 "#.....#",
	 "#######"],
	# Level 3
	["########",
	 "#......#",
	 "#.X.X..#",
	 "#......#",
	 "#.@.@..#",
	 "#..P...#",
	 "########"],
	# Level 4
	["########",
	 "#......#",
	 "#.X.X..#",
	 "#.@....#",
	 "#....@.#",
	 "#...P..#",
	 "#......#",
	 "########"],
	# Level 5
	["##########",
	 "#........#",
	 "#.X.X.X..#",
	 "#........#",
	 "#.@.@.@..#",
	 "#...P....#",
	 "#........#",
	 "##########"]
]

var current_level: int = 0
var grid: Array = []
var entities: Array = []
var player_pos: Vector2i = Vector2i(0, 0)
var grid_rows: int = 0
var grid_cols: int = 0
var offset: Vector2 = Vector2.ZERO
var move_count: int = 0
var targets_count: int = 0
var level_won: bool = false

# Undo stack – each entry is {player: Vector2i, entities: Array}
var undo_stack: Array = []

# Visual nodes
var cell_nodes: Array = []
var entity_nodes: Dictionary = {}

# HUD references (rebuilt each level load)
var lbl_level: Label
var lbl_moves: Label
var lbl_boxes: Label
var lbl_center: Label
var hud_layer: CanvasLayer

# -----------------------------------------------------------------------
func _ready() -> void:
	_load_level(current_level)

# -----------------------------------------------------------------------
func _setup_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	# Level label – top left
	lbl_level = Label.new()
	lbl_level.add_theme_font_size_override("font_size", 22)
	lbl_level.add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))
	lbl_level.position = Vector2(16, 12)
	hud_layer.add_child(lbl_level)

	# Move counter – top centre
	lbl_moves = Label.new()
	lbl_moves.add_theme_font_size_override("font_size", 22)
	lbl_moves.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	lbl_moves.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_moves.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lbl_moves.offset_bottom = 40
	hud_layer.add_child(lbl_moves)

	# Boxes on target – top right
	lbl_boxes = Label.new()
	lbl_boxes.add_theme_font_size_override("font_size", 22)
	lbl_boxes.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	lbl_boxes.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	lbl_boxes.offset_left = -220
	lbl_boxes.offset_bottom = 40
	hud_layer.add_child(lbl_boxes)

	# Centre win / complete message
	lbl_center = Label.new()
	lbl_center.add_theme_font_size_override("font_size", 36)
	lbl_center.add_theme_color_override("font_color", Color.WHITE)
	lbl_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_center.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lbl_center.offset_left  = -320
	lbl_center.offset_right = 320
	lbl_center.offset_top   = -80
	lbl_center.offset_bottom = 80
	lbl_center.visible = false
	hud_layer.add_child(lbl_center)

	# Controls hint – bottom centre
	var hint = Label.new()
	hint.text = "Arrow Keys / WASD: Move  |  Z: Undo  |  R: Restart  |  N: Next Level  |  M / Esc: Menu"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.5, 0.6, 0.8))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top    = -36
	hint.offset_bottom = -8
	hud_layer.add_child(hint)

# -----------------------------------------------------------------------
func _load_level(idx: int) -> void:
	# Free ALL children from previous level (grid visuals + old HUD)
	for child in get_children():
		child.queue_free()

	cell_nodes.clear()
	entity_nodes.clear()
	undo_stack.clear()
	move_count    = 0
	targets_count = 0
	level_won     = false

	# Wait one frame so queue_free nodes are actually gone before we rebuild
	await get_tree().process_frame

	var level_data: Array = levels[idx]
	grid_rows = level_data.size()
	grid_cols = (level_data[0] as String).length()

	# Centre grid on 1280×720, leaving 50 px at top for HUD
	var total_w: float = grid_cols * CELL
	var total_h: float = grid_rows * CELL
	offset = Vector2(
		(1280.0 - total_w) / 2.0,
		(720.0  - total_h) / 2.0 + 25.0
	)

	# ---------- Parse level string ----------
	grid     = []
	entities = []

	for r in range(grid_rows):
		grid.append([])
		entities.append([])
		for _c in range(grid_cols):
			grid[r].append(FLOOR)
			entities[r].append(ENT_NONE)

		var row_str: String = level_data[r]
		for c in range(row_str.length()):
			var ch: String = row_str[c]
			match ch:
				'#':
					grid[r][c] = WALL
				'.':
					grid[r][c] = FLOOR
				'P':
					grid[r][c]   = FLOOR
					entities[r][c] = ENT_PLAYER
					player_pos    = Vector2i(c, r)
				'X':
					grid[r][c] = TARGET
					targets_count += 1
				'@':
					grid[r][c]   = FLOOR
					entities[r][c] = ENT_BOX
				'*':
					grid[r][c]   = TARGET
					entities[r][c] = ENT_BOX_ON_TARGET
					targets_count += 1

	# ---------- Background ----------
	var bg = ColorRect.new()
	bg.size  = Vector2(1280, 720)
	bg.color = Color(0.08, 0.08, 0.18, 1.0)
	add_child(bg)

	# ---------- Draw grid cells ----------
	for r in range(grid_rows):
		cell_nodes.append([])
		for c in range(grid_cols):
			var world_x: float = c * CELL + offset.x
			var world_y: float = r * CELL + offset.y

			# Base floor rect
			var rect = ColorRect.new()
			rect.size     = Vector2(CELL - 2, CELL - 2)
			rect.position = Vector2(world_x + 1, world_y + 1)

			match grid[r][c]:
				WALL:
					rect.color = Color(0.25, 0.25, 0.40, 1.0)
					# Highlight top edge
					var top_edge = ColorRect.new()
					top_edge.size     = Vector2(CELL - 2, 4)
					top_edge.color    = Color(0.42, 0.42, 0.62, 1.0)
					top_edge.position = rect.position
					add_child(top_edge)
				FLOOR:
					rect.color = Color(0.14, 0.14, 0.25, 1.0)
				TARGET:
					rect.color = Color(0.14, 0.14, 0.25, 1.0)
					# Draw a cross/+ target marker
					var cx: float = world_x + CELL / 2.0
					var cy: float = world_y + CELL / 2.0
					var h_bar = ColorRect.new()
					h_bar.size     = Vector2(CELL - 24, 5)
					h_bar.color    = Color(0.25, 0.9, 0.25, 0.85)
					h_bar.position = Vector2(cx - (CELL - 24) / 2.0, cy - 2.5)
					add_child(h_bar)
					var v_bar = ColorRect.new()
					v_bar.size     = Vector2(5, CELL - 24)
					v_bar.color    = Color(0.25, 0.9, 0.25, 0.85)
					v_bar.position = Vector2(cx - 2.5, cy - (CELL - 24) / 2.0)
					add_child(v_bar)

			add_child(rect)
			cell_nodes[r].append(rect)

	# ---------- Draw entities ----------
	for r in range(grid_rows):
		for c in range(grid_cols):
			if entities[r][c] != ENT_NONE:
				_draw_entity(Vector2i(c, r), entities[r][c])

	# ---------- HUD ----------
	_setup_hud()
	_update_hud()

# -----------------------------------------------------------------------
# Draw (or redraw) a single entity visual at a grid coordinate.
# Passing ENT_NONE removes any existing visual.
func _draw_entity(coord: Vector2i, ent_type: int) -> void:
	# Remove stale visual
	if entity_nodes.has(coord):
		var old = entity_nodes[coord]
		if is_instance_valid(old):
			old.queue_free()
		entity_nodes.erase(coord)

	if ent_type == ENT_NONE:
		return

	var c: int = coord.x
	var r: int = coord.y
	var wx: float = c * CELL + offset.x
	var wy: float = r * CELL + offset.y

	var node: ColorRect = ColorRect.new()

	match ent_type:
		ENT_PLAYER:
			# Body
			node.size     = Vector2(CELL - 16, CELL - 16)
			node.color    = Color(0.25, 0.60, 1.0, 1.0)
			node.position = Vector2(wx + 8, wy + 8)

			# Eyes (drawn after body so z-order is above)
			var eye_l = ColorRect.new()
			eye_l.size     = Vector2(9, 9)
			eye_l.color    = Color(1.0, 1.0, 1.0, 1.0)
			eye_l.position = node.position + Vector2(8, 12)
			add_child(eye_l)

			var eye_r = ColorRect.new()
			eye_r.size     = Vector2(9, 9)
			eye_r.color    = Color(1.0, 1.0, 1.0, 1.0)
			eye_r.position = node.position + Vector2(27, 12)
			add_child(eye_r)

			# Pupils
			var pup_l = ColorRect.new()
			pup_l.size     = Vector2(4, 4)
			pup_l.color    = Color(0.1, 0.1, 0.8, 1.0)
			pup_l.position = eye_l.position + Vector2(2, 2)
			add_child(pup_l)

			var pup_r = ColorRect.new()
			pup_r.size     = Vector2(4, 4)
			pup_r.color    = Color(0.1, 0.1, 0.8, 1.0)
			pup_r.position = eye_r.position + Vector2(2, 2)
			add_child(pup_r)

		ENT_BOX:
			node.size     = Vector2(CELL - 10, CELL - 10)
			node.color    = Color(0.70, 0.45, 0.15, 1.0)
			node.position = Vector2(wx + 5, wy + 5)

			var inner = ColorRect.new()
			inner.size     = Vector2(CELL - 28, CELL - 28)
			inner.color    = Color(0.88, 0.62, 0.28, 1.0)
			inner.position = node.position + Vector2(9, 9)
			add_child(inner)

		ENT_BOX_ON_TARGET:
			node.size     = Vector2(CELL - 10, CELL - 10)
			node.color    = Color(0.15, 0.70, 0.20, 1.0)
			node.position = Vector2(wx + 5, wy + 5)

			var inner = ColorRect.new()
			inner.size     = Vector2(CELL - 28, CELL - 28)
			inner.color    = Color(0.35, 1.0, 0.40, 1.0)
			inner.position = node.position + Vector2(9, 9)
			add_child(inner)

			# Tick mark (two rects forming a check)
			var tick_h = ColorRect.new()
			tick_h.size     = Vector2(26, 6)
			tick_h.color    = Color(0.0, 0.35, 0.05, 1.0)
			tick_h.position = node.position + Vector2(12, 32)
			add_child(tick_h)

			var tick_v = ColorRect.new()
			tick_v.size     = Vector2(6, 18)
			tick_v.color    = Color(0.0, 0.35, 0.05, 1.0)
			tick_v.position = node.position + Vector2(12, 20)
			add_child(tick_v)

	add_child(node)
	entity_nodes[coord] = node

# -----------------------------------------------------------------------
func _count_boxes_on_targets() -> int:
	var count: int = 0
	for r in range(grid_rows):
		for c in range(grid_cols):
			if entities[r][c] == ENT_BOX_ON_TARGET:
				count += 1
	return count

# -----------------------------------------------------------------------
func _update_hud() -> void:
	if not is_instance_valid(lbl_level):
		return
	lbl_level.text = "LEVEL  " + str(current_level + 1) + " / " + str(levels.size())
	lbl_moves.text = "Moves: " + str(move_count)
	var on_target: int = _count_boxes_on_targets()
	lbl_boxes.text = "Boxes: " + str(on_target) + " / " + str(targets_count)

# -----------------------------------------------------------------------
func _push_undo() -> void:
	var state: Dictionary = {
		"player":   player_pos,
		"entities": []
	}
	for r in range(grid_rows):
		state["entities"].append(entities[r].duplicate())
	undo_stack.append(state)

# -----------------------------------------------------------------------
func _undo() -> void:
	if undo_stack.is_empty():
		return
	var state: Dictionary = undo_stack.pop_back()
	player_pos = state["player"]
	entities   = state["entities"]

	# Redraw all entities
	for node in entity_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	entity_nodes.clear()

	for r in range(grid_rows):
		for c in range(grid_cols):
			if entities[r][c] != ENT_NONE:
				_draw_entity(Vector2i(c, r), entities[r][c])

	if move_count > 0:
		move_count -= 1
	level_won = false
	if is_instance_valid(lbl_center):
		lbl_center.visible = false
	_update_hud()

# -----------------------------------------------------------------------
func _try_move(delta: Vector2i) -> void:
	if level_won:
		return

	var new_pos: Vector2i = player_pos + delta
	var nr: int = new_pos.y
	var nc: int = new_pos.x

	# Bounds check
	if nr < 0 or nr >= grid_rows or nc < 0 or nc >= grid_cols:
		return
	# Wall check
	if grid[nr][nc] == WALL:
		return

	var ent: int = entities[nr][nc]

	if ent == ENT_BOX or ent == ENT_BOX_ON_TARGET:
		# Attempt to push the box one more step in the same direction
		var box_new: Vector2i = new_pos + delta
		var bnr: int = box_new.y
		var bnc: int = box_new.x

		if bnr < 0 or bnr >= grid_rows or bnc < 0 or bnc >= grid_cols:
			return
		if grid[bnr][bnc] == WALL:
			return
		if entities[bnr][bnc] != ENT_NONE:
			return  # another entity blocks the push

		_push_undo()

		# Clear box's old cell
		entities[new_pos.y][new_pos.x] = ENT_NONE
		_draw_entity(new_pos, ENT_NONE)

		# Place box in new cell
		if grid[bnr][bnc] == TARGET:
			entities[bnr][bnc] = ENT_BOX_ON_TARGET
		else:
			entities[bnr][bnc] = ENT_BOX
		_draw_entity(box_new, entities[bnr][bnc])

		# Move player into the box's old cell
		entities[player_pos.y][player_pos.x] = ENT_NONE
		_draw_entity(player_pos, ENT_NONE)
		player_pos = new_pos
		entities[nr][nc] = ENT_PLAYER
		_draw_entity(new_pos, ENT_PLAYER)

		move_count += 1
		_update_hud()
		_check_win()

	else:
		# Empty floor or target cell – just move the player
		_push_undo()

		entities[player_pos.y][player_pos.x] = ENT_NONE
		_draw_entity(player_pos, ENT_NONE)
		player_pos = new_pos
		entities[nr][nc] = ENT_PLAYER
		_draw_entity(new_pos, ENT_PLAYER)

		move_count += 1
		_update_hud()

# -----------------------------------------------------------------------
func _check_win() -> void:
	if _count_boxes_on_targets() >= targets_count:
		level_won = true
		_update_hud()
		if not is_instance_valid(lbl_center):
			return
		if current_level >= levels.size() - 1:
			lbl_center.text = "YOU BEAT ALL LEVELS!\nMoves: " + str(move_count) + "\n\nR  Play Again    M  Menu"
		else:
			lbl_center.text = "LEVEL COMPLETE!\nMoves: " + str(move_count) + "\n\nN  Next Level    R  Restart"
		lbl_center.visible = true

# -----------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var kev := event as InputEventKey
	if not kev.pressed or kev.echo:
		return

	match kev.keycode:
		KEY_UP,    KEY_W: _try_move(Vector2i( 0, -1))
		KEY_DOWN,  KEY_S: _try_move(Vector2i( 0,  1))
		KEY_LEFT,  KEY_A: _try_move(Vector2i(-1,  0))
		KEY_RIGHT, KEY_D: _try_move(Vector2i( 1,  0))

		KEY_Z:
			_undo()

		KEY_R:
			_load_level(current_level)

		KEY_N:
			if level_won and current_level < levels.size() - 1:
				current_level += 1
				_load_level(current_level)

		KEY_M, KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
