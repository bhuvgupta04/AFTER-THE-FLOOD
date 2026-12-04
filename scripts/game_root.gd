extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")

@export var world_seed: int = 482917
@export var terrain_size: float = 160.0
@export var terrain_resolution: int = 128

var player: CharacterBody3D
var objective: Label
var subtitle: Label
var prompt: Label
var journal_panel: PanelContainer
var journal_text: Label
var hud_layer: CanvasLayer
var tutorial_overlay: Control
var tutorial_story: bool = false
var game_started: bool = false
var direction_arrow: Node3D
var gate_panel: MeshInstance3D
var interactables: Array[Node3D] = []
var plants: Array[Node3D] = []
var restored := false
var scanner := false
var memory := false
var journal_open := false
var storm_started := false
var storm_finished := false
var quest_stage := 0
var ecological_health := 0
var food_security := 0
var infrastructure_resilience := 0
var community_resilience := 0
var message := "Find Mira in the flooded hamlet."
var ending_title := ""
var ending_body := ""

# Easy repair minigame state.
var repair_panel: PanelContainer
var repair_sequence: Array[int] = []
var repair_step := 0
var repair_target: Node3D
var repair_active := false
var repair_time_left: float = 0.0
var repair_time_limit: float = 0.0
var repair_timer_label: Label


const QUESTS := [
	"Speak with Mira in the Flooded Hamlet.",
	"Restore crop diversity at Mira's seed beds.",
	"Find Noah in the Drowned Fields.",
	"Repair Noah's water-powered workshop.",
	"Speak with Elder Rowan in the Whispering Wetlands.",
	"Stabilize the hillside with native trees.",
	"Find Lena in the Broken Woods.",
	"Restore the wetland's living water filter.",
	"Reach the Highland Observatory and activate the warning beacon.",
	"Begin the Last Storm resilience test at the observatory console."
]

func _ready() -> void:
	_make_environment()
	_make_world()
	_make_player()
	_make_world_border()
	_make_hud()
	_make_direction_arrow()
	_show_tutorial()
	_update_objective()

func _make_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.045, 0.08)
	sky_mat.sky_horizon_color = Color(0.24, 0.34, 0.38)
	sky_mat.ground_bottom_color = Color(0.012, 0.025, 0.02)
	sky_mat.ground_horizon_color = Color(0.16, 0.23, 0.19)
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.06
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.40, 0.45)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88
	env.tonemap_white = 1.15
	# A light atmospheric veil makes the valley feel deep without expensive volumetrics.
	env.fog_enabled = true
	env.fog_light_color = Color(0.28, 0.36, 0.34)
	env.fog_light_energy = 0.48
	env.fog_density = 0.0065
	env.fog_sky_affect = 0.42
	env.fog_height = 7.0
	env.fog_height_density = 0.035
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -32, 0)
	sun.light_color = Color(0.72, 0.58, 0.42)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 125.0
	sun.directional_shadow_fade_start = 0.82
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 145, 0)
	fill.light_color = Color(0.22, 0.34, 0.42)
	fill.light_energy = 0.28
	fill.shadow_enabled = false
	add_child(fill)
	# Subtle bloom works well for the beacon, memory seed and restored water highlights.
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_strength = 0.9
	env.glow_bloom = 0.12

func _height(x: float, z: float) -> float:
	var h := sin(x * 0.055 + float(world_seed % 17)) * 0.8
	h += cos(z * 0.047) * 0.8 + sin((x + z) * 0.025) * 1.0
	h += maxf(0.0, 1.0 - Vector2(x - 48.0, z + 55.0).length() / 35.0) * 7.0
	h += maxf(0.0, 1.0 - Vector2(x + 45.0, z - 22.0).length() / 30.0) * 4.0
	h += maxf(0.0, 1.0 - Vector2(x - 5.0, z + 72.0).length() / 28.0) * 8.0
	h -= maxf(0.0, 1.0 - absf(x) / 13.0) * 0.65
	# Carve a real river channel into the terrain so the water is visible rather than hidden under the ground.
	if z > -62.0 and z < 54.0:
		var river_edge := maxf(0.0, 1.0 - absf(x) / 7.2)
		h -= river_edge * river_edge * 3.2
	return h

func _make_world() -> void:
	_make_terrain()
	_make_river()
	_make_biome_landmarks()
	_make_hamlet()
	_make_quest_characters_and_objects()
	_make_biome_details()
	_make_grass()

func _make_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := terrain_size * 0.5
	var step := terrain_size / float(terrain_resolution)
	for z in range(terrain_resolution):
		for x in range(terrain_resolution):
			var x0 := -half + float(x) * step
			var z0 := -half + float(z) * step
			var x1 := x0 + step
			var z1 := z0 + step
			var a := Vector3(x0, _height(x0, z0), z0)
			var b := Vector3(x0, _height(x0, z1), z1)
			var c := Vector3(x1, _height(x1, z0), z0)
			var d := Vector3(x1, _height(x1, z1), z1)
			st.set_color(_ground_color(z0, x0)); st.add_vertex(a)
			st.set_color(_ground_color(z1, x0)); st.add_vertex(b)
			st.set_color(_ground_color(z0, x1)); st.add_vertex(c)
			st.set_color(_ground_color(z0, x1)); st.add_vertex(c)
			st.set_color(_ground_color(z1, x0)); st.add_vertex(b)
			st.set_color(_ground_color(z1, x1)); st.add_vertex(d)
	st.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = "SeededFiveBiomeTerrain"
	terrain.mesh = st.commit()
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain_mat.roughness = 1.0
	terrain.material_override = terrain_mat
	add_child(terrain)
	# The collider is generated from exactly the same height function as the visible terrain.
	var body := StaticBody3D.new()
	body.name = "TerrainCollision"
	body.scale = Vector3(step, 1.0, step)
	var collision := CollisionShape3D.new()
	var heightmap := HeightMapShape3D.new()
	heightmap.map_width = terrain_resolution + 1
	heightmap.map_depth = terrain_resolution + 1
	var heights := PackedFloat32Array()
	heights.resize((terrain_resolution + 1) * (terrain_resolution + 1))
	for hz in range(terrain_resolution + 1):
		for hx in range(terrain_resolution + 1):
			var wx := -half + float(hx) * step
			var wz := -half + float(hz) * step
			heights[hz * (terrain_resolution + 1) + hx] = _height(wx, wz)
	heightmap.map_data = heights
	collision.shape = heightmap
	body.add_child(collision)
	add_child(body)

func _ground_color(z: float, x: float) -> Color:
	# Greener ground palette with subtle variation so the valley reads as living grassland.
	var variation := 0.025 * sin(x * 0.31 + z * 0.17) + 0.018 * cos(z * 0.43)
	if z > 28.0: return Color(0.14 + variation, 0.29 + variation, 0.10 + variation) # Hamlet grass
	if z > 0.0: return Color(0.18 + variation, 0.34 + variation, 0.12 + variation) # Fields
	if z > -28.0: return Color(0.10 + variation, 0.31 + variation, 0.13 + variation) # Wetlands
	if z > -55.0: return Color(0.08 + variation, 0.25 + variation, 0.09 + variation) # Woods
	return Color(0.15 + variation, 0.28 + variation, 0.12 + variation) # Highlands

func _make_river() -> void:
	# Simple river surface that follows the carved terrain channel instead of hovering.
	var water := MeshInstance3D.new()
	water.name = "FloodedRiver"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_width := 4.25
	var z_start := -62.0
	var z_end := 54.0
	var segments := 58
	for i in range(segments):
		var z0 := lerpf(z_start, z_end, float(i) / float(segments))
		var z1 := lerpf(z_start, z_end, float(i + 1) / float(segments))
		var x0l := -half_width
		var x0r := half_width
		var x1l := -half_width
		var x1r := half_width
		var y0l := _height(x0l, z0) + 0.08
		var y0r := _height(x0r, z0) + 0.08
		var y1l := _height(x1l, z1) + 0.08
		var y1r := _height(x1r, z1) + 0.08
		st.set_uv(Vector2(0, float(i) / float(segments))); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x0l, y0l, z0))
		st.set_uv(Vector2(1, float(i) / float(segments))); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x0r, y0r, z0))
		st.set_uv(Vector2(1, float(i + 1) / float(segments))); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x1r, y1r, z1))
		st.set_uv(Vector2(0, float(i) / float(segments))); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x0l, y0l, z0))
		st.set_uv(Vector2(1, float(i + 1) / float(segments))); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x1r, y1r, z1))
		st.set_uv(Vector2(0, float(i + 1) / float(segments))); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x1l, y1l, z1))
	water.mesh = st.commit()
	var river_mat: StandardMaterial3D = _mat(Color(0.22, 0.34, 0.39))
	river_mat.metallic = 0.08
	river_mat.roughness = 0.22
	water.material_override = river_mat
	add_child(water)
	# Banks also follow the terrain so they never float above or sink below it.
	for side in [-1.0, 1.0]:
		var bank := MeshInstance3D.new()
		bank.name = "RiverBank"
		var bst := SurfaceTool.new()
		bst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var inner_x: float = side * half_width
		var outer_x: float = side * 5.7
		for i in range(segments):
			var z0 := lerpf(z_start, z_end, float(i) / float(segments))
			var z1 := lerpf(z_start, z_end, float(i + 1) / float(segments))
			var a := Vector3(inner_x, _height(inner_x, z0) + 0.03, z0)
			var b := Vector3(outer_x, _height(outer_x, z0) + 0.03, z0)
			var c := Vector3(outer_x, _height(outer_x, z1) + 0.03, z1)
			var d := Vector3(inner_x, _height(inner_x, z1) + 0.03, z1)
			bst.set_normal(Vector3.UP); bst.add_vertex(a); bst.set_normal(Vector3.UP); bst.add_vertex(b); bst.set_normal(Vector3.UP); bst.add_vertex(c)
			bst.set_normal(Vector3.UP); bst.add_vertex(a); bst.set_normal(Vector3.UP); bst.add_vertex(c); bst.set_normal(Vector3.UP); bst.add_vertex(d)
		bank.mesh = bst.commit()
		bank.material_override = _mat(Color(0.30, 0.29, 0.22))
		add_child(bank)

func _make_world_border() -> void:
	# Invisible collision walls around the playable 160 x 160 valley.
	var half := terrain_size * 0.5 + 1.5
	var wall_height := 14.0
	var thickness := 2.0
	var walls := [
		[Vector3(0, wall_height * 0.5, -half), Vector3(terrain_size + 4.0, wall_height, thickness)],
		[Vector3(0, wall_height * 0.5, half), Vector3(terrain_size + 4.0, wall_height, thickness)],
		[Vector3(-half, wall_height * 0.5, 0), Vector3(thickness, wall_height, terrain_size + 4.0)],
		[Vector3(half, wall_height * 0.5, 0), Vector3(thickness, wall_height, terrain_size + 4.0)]
	]
	for i in range(walls.size()):
		var body := StaticBody3D.new()
		body.name = "WorldBorder_%d" % i
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = walls[i][1]
		shape_node.shape = shape
		shape_node.position = walls[i][0]
		body.add_child(shape_node)
		add_child(body)

func _make_direction_arrow() -> void:
	direction_arrow = Node3D.new()
	direction_arrow.name = "QuestDirectionArrow"
	direction_arrow.visible = false
	add_child(direction_arrow)
	var shaft := MeshInstance3D.new()
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.18, 0.18, 1.35)
	shaft.mesh = shaft_mesh
	shaft.position.z = -0.67
	shaft.material_override = _mat(Color(0.18, 0.95, 0.38))
	direction_arrow.add_child(shaft)
	var head := MeshInstance3D.new()
	var head_mesh: CylinderMesh = CylinderMesh.new()
	head_mesh.bottom_radius = 0.42
	head_mesh.top_radius = 0.0
	head_mesh.height = 0.75
	head.mesh = head_mesh
	head.rotation_degrees.x = -90.0
	head.position.z = -1.55
	head.material_override = _mat(Color(0.25, 1.0, 0.42))
	direction_arrow.add_child(head)

func _show_tutorial() -> void:
	if has_node("/root/MusicManager"):
		MusicManager.start_music()
	if not is_instance_valid(hud_layer): return
	tutorial_overlay = Control.new()
	tutorial_overlay.name = "TutorialOverlay"
	tutorial_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_layer.add_child(tutorial_overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.035, 0.045, 0.94)
	tutorial_overlay.add_child(shade)
	var box := VBoxContainer.new()
	box.anchor_left = 0.5; box.anchor_right = 0.5
	box.anchor_top = 0.5; box.anchor_bottom = 0.5
	box.offset_left = -430; box.offset_right = 430
	box.offset_top = -270; box.offset_bottom = 260
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	tutorial_overlay.add_child(box)
	var title := Label.new()
	title.text = "AFTER THE FLOOD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	box.add_child(title)
	var tutorial := Label.new()
	tutorial.name = "TutorialText"
	tutorial.text = "TUTORIAL\n\nWASD / ARROW KEYS  —  Move\nSHIFT  —  Run\nSPACE  —  Jump\nMOUSE  —  Look around\nE  —  Interact with people and machines (easy repair minigames)\nF  —  Scan the environment\nJ  —  Open the field journal\n\nFollow the GREEN ARROW to your current objective.\nStay inside the world border."
	tutorial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial.add_theme_font_size_override("font_size", 20)
	box.add_child(tutorial)
	var next := Button.new()
	next.name = "NextButton"
	next.text = "NEXT"
	next.custom_minimum_size = Vector2(260, 58)
	next.add_theme_font_size_override("font_size", 22)
	next.pressed.connect(_tutorial_next)
	box.add_child(next)
	game_started = false
	player.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _tutorial_next() -> void:
	if tutorial_story:
		_start_game_from_tutorial()
		return
	tutorial_story = true
	var box := tutorial_overlay.get_child(1) as VBoxContainer
	if box == null: return
	var tutorial := box.get_node_or_null("TutorialText") as Label
	if tutorial:
		tutorial.text = "THE STORY\n\nA devastating flood has reshaped the valley.\nCommunities, farms and ecosystems are struggling to recover.\n\nYou are Ari, a young survivor determined to help the valley rise again.\nWork with Mira, Noah, Elder Rowan and Lena to restore food, water, slopes and warning systems.\n\nEvery repair teaches the community something about resilience.\nYour journey begins in the Flooded Hamlet."
	var next := box.get_node_or_null("NextButton") as Button
	if next:
		next.text = "START GAME"

func _start_game_from_tutorial() -> void:
	game_started = true
	if is_instance_valid(tutorial_overlay):
		tutorial_overlay.queue_free()
	tutorial_overlay = null
	if is_instance_valid(player):
		player.set_physics_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	message = "Find Mira in the Flooded Hamlet. Follow the green arrow."
	_update_objective()

func _make_biome_landmarks() -> void:
	_add_zone_label("FLOODED HAMLET", Vector3(-22, _height(-22, 54) + 5, 54))
	_add_zone_label("DROWNED FIELDS", Vector3(18, _height(18, 20) + 5, 20))
	_add_zone_label("WHISPERING WETLANDS", Vector3(-22, _height(-22, -10) + 5, -10))
	_add_zone_label("BROKEN WOODS", Vector3(20, _height(20, -39) + 5, -39))
	_add_zone_label("HIGHLAND OBSERVATORY", Vector3(-4, _height(-4, -70) + 7, -70))
	# The old tower behind the warning system has been removed. The warning beacon is now
	# represented by the dedicated beacon console at the valley warning-system site.

func _add_zone_label(text_value: String, pos: Vector3) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.font_size = 34
	label.modulate = Color(0.93, 0.89, 0.76, 0.9)
	label.outline_size = 8
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _make_hamlet() -> void:
	var spots := [Vector3(-13, 0, 49), Vector3(-7, 0, 57), Vector3(9, 0, 51), Vector3(14, 0, 42)]
	for i in range(spots.size()):
		var p: Vector3 = spots[i]
		var house := Node3D.new()
		house.name = "HamletHouse_%02d" % i
		house.position = Vector3(p.x, _height(p.x, p.z), p.z)
		add_child(house)
		_box_child(house, "HouseBody", Vector3(4.0, 3.0, 3.4), Vector3(0, 1.5, 0), _mat(Color(0.22, 0.16, 0.12)), true)
		var roof := MeshInstance3D.new()
		var rm := PrismMesh.new()
		rm.size = Vector3(4.6, 1.6, 4.0)
		roof.mesh = rm
		roof.position.y = 3.65
		roof.material_override = _mat(Color(0.10, 0.09, 0.08))
		house.add_child(roof)
	# Multiple raised bridges across the river, each with a real walkable collider.
	for bridge_z in [47.0, 20.0, -8.0, -36.0]:
		_make_bridge(bridge_z)
	_make_river_crossing_barriers()

func _make_river_crossing_barriers() -> void:
	# Invisible barriers stop the player from walking through the river.
	# Gaps are left only at the four bridge crossings.
	var bridge_zs := [-36.0, -8.0, 20.0, 47.0]
	var z_start := -62.0
	var river_end := 54.0
	var safe_gap := 4.4
	var previous := z_start
	for bridge_z in bridge_zs:
		var segment_end: float = bridge_z - safe_gap
		if segment_end > previous:
			_make_river_blocker(previous, segment_end)
		previous = bridge_z + safe_gap
	if previous < river_end:
		_make_river_blocker(previous, river_end)

func _make_river_blocker(z0: float, z1: float) -> void:
	var mid_z: float = (z0 + z1) * 0.5
	var center_x: float = sin((mid_z + 8.0) * 0.055) * 1.55
	var river_y: float = _height(center_x, mid_z)
	var body := StaticBody3D.new()
	body.name = "RiverCrossingBlocker"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(9.2, 4.0, z1 - z0)
	collision.shape = shape
	collision.position = Vector3(center_x, river_y + 1.8, mid_z)
	body.add_child(collision)
	add_child(body)

func _make_bridge(bridge_z: float) -> void:
	var center_x := sin((bridge_z + 8.0) * 0.055) * 1.55
	var left_bank_y := _height(center_x - 6.5, bridge_z)
	var right_bank_y := _height(center_x + 6.5, bridge_z)
	var bridge_y := maxf(left_bank_y, right_bank_y) + 0.28
	var bridge_pos := Vector3(center_x, bridge_y, bridge_z)
	var bridge_name := "Bridge_%d" % int(bridge_z + 50.0)
	_box(bridge_name + "_Deck", Vector3(13, 0.45, 3.2), bridge_pos, _mat(Color(0.22, 0.14, 0.08)), true)
	for x in range(-6, 7, 2):
		_box(bridge_name + "_Plank", Vector3(1.7, 0.12, 3.4), bridge_pos + Vector3(float(x), 0.28, 0), _mat(Color(0.30, 0.19, 0.11)))

func _make_quest_characters_and_objects() -> void:
	_add_npc("Mira", "Farmer Mira", Vector3(-15, 0, 54), Color(0.46, 0.25, 0.08), "mira")
	_add_interactable("Mira's Seed Beds", "crop_beds", Vector3(-8, 0, 50), Color(0.48, 0.35, 0.18), "seed_beds")
	_add_npc("Noah", "Inventor Noah", Vector3(17, 0, 18), Color(0.10, 0.30, 0.44), "noah")
	_add_interactable("Workshop Generator", "generator", Vector3(11, 0, 13), Color(0.38, 0.43, 0.39), "generator")
	_add_npc("Elder Rowan", "Elder Rowan", Vector3(-16, 0, -10), Color(0.28, 0.22, 0.15), "rowan")
	_add_interactable("Unstable Hillside", "hillside", Vector3(-9, 0, -18), Color(0.42, 0.34, 0.24), "hillside")
	_add_npc("Lena", "Naturalist Lena", Vector3(16, 0, -40), Color(0.10, 0.34, 0.16), "lena")
	_add_interactable("Wetland Filter", "wetland", Vector3(8, 0, -31), Color(0.24, 0.42, 0.32), "wetland")
	_add_interactable("Warning Beacon Console", "beacon", Vector3(7.0, 0, -61), Color(0.08, 0.34, 0.48), "beacon")
	_add_interactable("Last Storm Console", "storm_console", Vector3(9.2, 0, -64), Color(0.34, 0.24, 0.10), "storm_console")

func _add_face_features(parent: Node3D, face_y: float, skin: Color) -> void:
	# All facial features are attached directly to the NPC's main head sphere.
	# There is no separate face plate, so the face cannot become elongated or detached.
	var head_radius := 0.28
	var eye_y := face_y + 0.050
	var eye_z := -sqrt(maxf(0.0, head_radius * head_radius - (eye_y - face_y) * (eye_y - face_y))) - 0.004
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.035
		eye_mesh.height = 0.046
		eye.mesh = eye_mesh
		eye.scale = Vector3(1.0, 0.82, 0.32)
		eye.position = Vector3(side * 0.085, eye_y, eye_z)
		eye.material_override = _mat(Color(0.82, 0.82, 0.74))
		parent.add_child(eye)

		var pupil := MeshInstance3D.new()
		var pupil_mesh := SphereMesh.new()
		pupil_mesh.radius = 0.014
		pupil_mesh.height = 0.028
		pupil.mesh = pupil_mesh
		pupil.scale = Vector3(1.0, 0.85, 0.25)
		pupil.position = Vector3(side * 0.085, eye_y, eye_z - 0.016)
		pupil.material_override = _mat(Color(0.018, 0.012, 0.01))
		parent.add_child(pupil)

		var brow := MeshInstance3D.new()
		var brow_mesh := BoxMesh.new()
		brow_mesh.size = Vector3(0.10, 0.016, 0.014)
		brow.mesh = brow_mesh
		brow.position = Vector3(side * 0.085, face_y + 0.105, -0.255)
		brow.rotation.z = side * deg_to_rad(4.0)
		brow.material_override = _mat(Color(0.045, 0.025, 0.018))
		parent.add_child(brow)

	var nose := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.019
	nose_mesh.height = 0.038
	nose.mesh = nose_mesh
	nose.scale = Vector3(1.0, 0.90, 0.30)
	nose.position = Vector3(0, face_y, -0.281)
	nose.material_override = _mat(skin.lightened(0.03))
	parent.add_child(nose)

	var mouth := MeshInstance3D.new()
	var mouth_mesh := BoxMesh.new()
	mouth_mesh.size = Vector3(0.085, 0.012, 0.010)
	mouth.mesh = mouth_mesh
	mouth.position = Vector3(0, face_y - 0.060, -0.273)
	mouth.material_override = _mat(Color(0.16, 0.035, 0.03))
	parent.add_child(mouth)

func _add_npc(npc_name: String, label: String, pos: Vector3, color: Color, kind: String) -> void:
	var npc := Node3D.new()
	npc.name = npc_name
	npc.position = Vector3(pos.x, _height(pos.x, pos.z), pos.z)
	npc.set_meta("interactable", true)
	npc.set_meta("kind", kind)
	npc.set_meta("label", label)
	add_child(npc)

	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.68, 0.82, 0.42)
	torso.mesh = tm
	torso.position.y = 1.05
	torso.material_override = _mat(color)
	npc.add_child(torso)

	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := CapsuleMesh.new()
		lm.radius = 0.13
		lm.height = 0.68
		leg.mesh = lm
		leg.position = Vector3(side * 0.18, 0.50, 0)
		leg.material_override = _mat(Color(0.18, 0.20, 0.21))
		npc.add_child(leg)

		var arm := MeshInstance3D.new()
		var am := CapsuleMesh.new()
		am.radius = 0.10
		am.height = 0.70
		arm.mesh = am
		arm.position = Vector3(side * 0.46, 1.08, 0)
		arm.rotation.z = side * deg_to_rad(7.0)
		arm.material_override = _mat(color.darkened(0.08))
		npc.add_child(arm)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.28
	hm.height = 0.56
	head.mesh = hm
	head.position.y = 1.78
	head.material_override = _mat(Color(0.58, 0.38, 0.25))
	npc.add_child(head)

	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.30
	hair_mesh.height = 0.60
	hair.mesh = hair_mesh
	hair.position = Vector3(0, 1.91, 0.02)
	hair.scale = Vector3(1.0, 0.55, 1.0)
	hair.material_override = _mat(Color(0.045, 0.028, 0.018))
	npc.add_child(hair)

	var accessory := MeshInstance3D.new()
	var accessory_mesh := CylinderMesh.new()
	accessory_mesh.top_radius = 0.33
	accessory_mesh.bottom_radius = 0.38
	accessory_mesh.height = 0.10
	accessory.mesh = accessory_mesh
	accessory.position.y = 2.02
	accessory.material_override = _mat(color.lightened(0.10))
	npc.add_child(accessory)
	_add_face_features(npc, 1.80, Color(0.58, 0.38, 0.25))

	var collision_body := StaticBody3D.new()
	collision_body.name = "CharacterCollision"
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	collision_body.add_child(collision)
	npc.add_child(collision_body)

	var name_tag := Label3D.new()
	name_tag.text = label.to_upper() + "  •  !"
	name_tag.font_size = 25
	name_tag.modulate = Color(1.0, 0.88, 0.62)
	name_tag.outline_size = 5
	name_tag.position.y = 2.35
	npc.add_child(name_tag)
	interactables.append(npc)

func _add_interactable(label: String, kind: String, pos: Vector3, color: Color, shape_kind: String) -> void:
	var obj := Node3D.new()
	obj.name = kind
	obj.position = Vector3(pos.x, _height(pos.x, pos.z), pos.z)
	obj.set_meta("interactable", true)
	obj.set_meta("kind", kind)
	obj.set_meta("label", label)
	add_child(obj)

	if shape_kind == "seed_beds":
		for i in range(3):
			_box_child(obj, "RaisedBed", Vector3(2.0, 0.35, 1.4), Vector3(float(i - 1) * 2.2, 0.2, 0), _mat(Color(0.29, 0.20, 0.13)), true)
			for j in range(3):
				_plant(Vector3(obj.position.x + float(i - 1) * 2.2 - 0.45 + float(j) * 0.45, obj.position.y + 0.38, obj.position.z), true)
	elif shape_kind == "generator":
		_make_generator_graphics(obj, color)
	elif shape_kind == "wetland":
		_make_filter_graphics(obj, color)
	elif shape_kind == "beacon":
		_make_beacon_graphics(obj, color)
	elif shape_kind == "storm_console":
		_make_console_graphics(obj, color, shape_kind)
	elif shape_kind == "hillside":
		_box_child(obj, "RetainingCrate", Vector3(2.6, 0.9, 1.5), Vector3(0, 0.45, 0), _mat(color), true)
		_box_child(obj, "HillsidePanel", Vector3(1.65, 0.62, 0.08), Vector3(0, 0.92, -0.78), _mat(Color(0.10, 0.12, 0.11)), false)
		for i in range(3):
			_box_child(obj, "SupportBeam", Vector3(0.16, 1.8, 0.16), Vector3(-0.9 + float(i) * 0.9, 1.25, 0), _mat(Color(0.24, 0.18, 0.12)), false)
		for x in [-0.52, 0.0, 0.52]:
			_sphere_child(obj, "StabilityLight", 0.09, Vector3(x, 1.02, -0.84), Color(0.76, 0.62, 0.24) if x != 0.0 else Color(0.28, 0.82, 0.46))
		_box_child(obj, "AnchorRod", Vector3(0.12, 0.12, 1.6), Vector3(1.12, 0.70, 0.0), _mat(Color(0.38, 0.31, 0.22)), false)
	else:
		_box_child(obj, "ObjectBase", Vector3(2.0, 0.8, 1.5), Vector3(0, 0.4, 0), _mat(color), true)
		_sphere_child(obj, "Signal", 0.38, Vector3(0, 1.15, 0), color)

	var tag := Label3D.new()
	tag.text = label.to_upper()
	tag.font_size = 20
	tag.modulate = Color(0.88, 0.94, 0.86)
	tag.position.y = 2.65
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	obj.add_child(tag)
	interactables.append(obj)

func _make_generator_graphics(obj: Node3D, color: Color) -> void:
	# Upgraded workshop generator: layered casing, vents, control panel, flywheel, gauges, pipes and warning lamp.
	_box_child(obj, "GeneratorBody", Vector3(2.5, 1.35, 1.55), Vector3(0, 0.78, 0), _mat(Color(0.16, 0.20, 0.20)), true)
	_box_child(obj, "GeneratorTop", Vector3(1.8, 0.18, 1.12), Vector3(0, 1.55, 0), _mat(color.lightened(0.12)), false)
	_box_child(obj, "GeneratorFrontPanel", Vector3(0.95, 0.48, 0.07), Vector3(0, 1.03, -0.80), _mat(Color(0.08, 0.12, 0.12)), false)
	for x in [-0.30, -0.10, 0.10, 0.30]:
		_box_child(obj, "Vent", Vector3(0.07, 0.25, 0.04), Vector3(x, 1.08, -0.845), _mat(Color(0.42, 0.45, 0.42)), false)
	for x in [-0.28, 0.0, 0.28]:
		_sphere_child(obj, "ControlButton", 0.075, Vector3(x, 0.88, -0.86), Color(0.76, 0.67, 0.22) if x == 0.0 else Color(0.35, 0.72, 0.48))
	var wheel := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.52; wm.bottom_radius = 0.52; wm.height = 0.16
	wheel.mesh = wm; wheel.rotation_degrees.x = 90; wheel.position = Vector3(-0.85, 0.80, -0.84)
	wheel.material_override = _mat(Color(0.07, 0.09, 0.09)); obj.add_child(wheel)
	var hub := _sphere_child(obj, "WheelHub", 0.16, Vector3(-0.85, 0.80, -0.94), Color(0.55, 0.58, 0.54))
	_sphere_child(obj, "StatusLamp", 0.15, Vector3(0.72, 1.34, -0.82), Color(0.25, 0.85, 0.55))
	_box_child(obj, "Exhaust", Vector3(0.22, 0.22, 1.35), Vector3(0.72, 1.95, 0.20), _mat(Color(0.46, 0.49, 0.46)), false)
	_sphere_child(obj, "ExhaustCap", 0.14, Vector3(0.72, 2.65, 0.20), Color(0.20, 0.22, 0.21))
	_box_child(obj, "FuelPipe", Vector3(0.16, 0.16, 1.4), Vector3(-0.60, 1.65, 0), _mat(Color(0.55, 0.48, 0.30)), false)
	_box_child(obj, "GeneratorSidePanel", Vector3(0.08, 0.72, 1.05), Vector3(-1.27, 0.86, 0), _mat(Color(0.10, 0.13, 0.13)), false)
	for y in [0.60, 0.84, 1.08]:
		_box_child(obj, "SideVent", Vector3(0.05, 0.08, 0.62), Vector3(-1.32, y, 0), _mat(Color(0.34, 0.38, 0.36)), false)
	_sphere_child(obj, "PressureGauge", 0.18, Vector3(0.28, 1.22, -0.88), Color(0.76, 0.72, 0.58))
	_sphere_child(obj, "GaugeNeedle", 0.045, Vector3(0.28, 1.22, -1.00), Color(0.16, 0.12, 0.10))
	_box_child(obj, "PipeJoint", Vector3(0.30, 0.22, 0.30), Vector3(0.72, 1.58, 0.20), _mat(Color(0.32, 0.35, 0.33)), false)

func _make_filter_graphics(obj: Node3D, color: Color) -> void:
	# Multi-stage wetland filter with tanks, pipes, valves and inspection caps.
	_box_child(obj, "FilterBase", Vector3(2.8, 0.45, 1.8), Vector3(0, 0.22, 0), _mat(Color(0.14, 0.20, 0.18)), true)
	for idx in range(3):
		var x := -0.78 + float(idx) * 0.78
		var tank := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.36; tm.bottom_radius = 0.36; tm.height = 1.55
		tank.mesh = tm; tank.position = Vector3(x, 1.05, 0)
		tank.material_override = _mat(Color(0.16, 0.40 + float(idx) * 0.04, 0.46))
		obj.add_child(tank)
		_sphere_child(obj, "TankCap", 0.38, Vector3(x, 1.84, 0), color.lightened(0.08))
		_sphere_child(obj, "TankGauge", 0.07, Vector3(x, 1.22, -0.39), Color(0.88, 0.80, 0.40))
	_box_child(obj, "FilterPipe", Vector3(2.2, 0.13, 0.13), Vector3(0, 1.48, -0.50), _mat(Color(0.62, 0.65, 0.58)), false)
	for x in [-0.78, 0.0, 0.78]:
		_box_child(obj, "Valve", Vector3(0.08, 0.34, 0.08), Vector3(x, 1.48, -0.50), _mat(Color(0.78, 0.65, 0.28)), false)
	_box_child(obj, "Outlet", Vector3(0.18, 0.18, 0.85), Vector3(1.42, 0.72, 0), _mat(Color(0.55, 0.58, 0.52)), false)
	_box_child(obj, "FilterFrameTop", Vector3(2.55, 0.10, 0.10), Vector3(0, 1.92, 0), _mat(Color(0.32, 0.36, 0.33)), false)
	for x in [-1.12, 1.12]:
		_box_child(obj, "FilterSupport", Vector3(0.12, 1.75, 0.12), Vector3(x, 1.02, 0.72), _mat(Color(0.25, 0.29, 0.27)), false)
	_sphere_child(obj, "FilterStatus", 0.13, Vector3(1.12, 1.58, -0.58), Color(0.25, 0.85, 0.55))

func _make_beacon_graphics(obj: Node3D, color: Color) -> void:
	# Compact warning beacon: mast, housing and an inactive vertical beam that is
	# enabled only after the warning system is repaired.
	_box_child(obj, "BeaconBase", Vector3(1.55, 0.30, 1.55), Vector3(0, 0.15, 0), _mat(Color(0.12, 0.16, 0.16)), true)
	_box_child(obj, "BeaconMast", Vector3(0.16, 2.20, 0.16), Vector3(0, 1.25, 0), _mat(Color(0.46, 0.50, 0.48)), false)
	_sphere_child(obj, "BeaconHead", 0.30, Vector3(0, 2.42, 0), Color(0.72, 0.78, 0.80))
	var light := SpotLight3D.new()
	light.name = "BeaconSkyLight"
	light.position = Vector3(0, 2.48, 0)
	light.rotation_degrees = Vector3(-90, 0, 0)
	light.light_color = Color(1.0, 1.0, 1.0)
	light.light_energy = 0.0
	light.spot_range = 55.0
	light.spot_angle = 7.0
	light.shadow_enabled = false
	obj.add_child(light)
	var beam := MeshInstance3D.new()
	beam.name = "BeaconWhiteBeam"
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.16
	beam_mesh.bottom_radius = 0.42
	beam_mesh.height = 28.0
	beam.mesh = beam_mesh
	beam.position = Vector3(0, 16.5, 0)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(1.0, 1.0, 1.0)
	beam_mat.emission_energy_multiplier = 4.0
	beam.material_override = beam_mat
	obj.add_child(beam)

func _make_console_graphics(obj: Node3D, color: Color, kind: String) -> void:
	# Field console with framed screen, buttons, status lights and antenna mast.
	_box_child(obj, "ConsoleBody", Vector3(1.9, 1.1, 1.25), Vector3(0, 0.58, 0), _mat(Color(0.14, 0.18, 0.18)), true)
	_box_child(obj, "ConsoleFrame", Vector3(1.25, 0.76, 0.08), Vector3(0, 1.12, -0.66), _mat(Color(0.07, 0.09, 0.09)), false)
	_box_child(obj, "ConsoleScreen", Vector3(1.05, 0.56, 0.045), Vector3(0, 1.12, -0.715), _mat(Color(0.06, 0.38, 0.46)), false)
	for x in [-0.48, -0.24, 0.0, 0.24, 0.48]:
		_box_child(obj, "Key", Vector3(0.13, 0.08, 0.10), Vector3(x, 0.79, -0.70), _mat(Color(0.33, 0.37, 0.36)), false)
	var lamp_color := Color(0.25, 0.9, 0.68) if kind == "beacon" else Color(0.92, 0.55, 0.24)
	_sphere_child(obj, "ConsoleLamp", 0.14, Vector3(0.68, 1.42, -0.68), lamp_color)
	_box_child(obj, "AntennaMast", Vector3(0.08, 1.35, 0.08), Vector3(0.68, 1.70, 0), _mat(Color(0.55, 0.58, 0.54)), false)
	var dish := MeshInstance3D.new()
	var dish_mesh := CylinderMesh.new()
	dish_mesh.top_radius = 0.30; dish_mesh.bottom_radius = 0.08; dish_mesh.height = 0.10
	dish.mesh = dish_mesh
	dish.rotation_degrees = Vector3(0, 0, 90)
	dish.position = Vector3(0.68, 2.40, 0)
	dish.material_override = _mat(color.lightened(0.10))
	obj.add_child(dish)

func _make_biome_details() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 220
	for i in range(230):
		var x := rng.randf_range(-73.0, 73.0)
		var z := rng.randf_range(-74.0, 74.0)
		# Permanent no-tree zones around every house. This prevents future random
		# generation from placing trunks/crowns inside house geometry.
		var house_clear := false
		for house_pos in [Vector3(-13, 0, 49), Vector3(-7, 0, 57), Vector3(9, 0, 51), Vector3(14, 0, 42)]:
			if Vector2(x, z).distance_to(Vector2(house_pos.x, house_pos.z)) < 4.2:
				house_clear = true
				break
		if house_clear:
			continue
		# Keep the river itself clear: no trees/rocks inside the water channel.
		if absf(x) < 6.0 or (absf(x) < 24.0 and absf(z) < 20.0):
			continue
		var zone_color := Color(0.25, 0.39, 0.22)
		if z < -55.0: zone_color = Color(0.08, 0.30, 0.12)
		elif z < -28.0: zone_color = Color(0.19, 0.32, 0.20)
		elif z < 0.0: zone_color = Color(0.26, 0.43, 0.31)
		elif z < 28.0: zone_color = Color(0.55, 0.47, 0.29)
		# Keep the route between the Workshop Generator and Wetland Filter clear.
		var between_machines := x > 2.0 and x < 18.0 and z > -34.0 and z < 16.0
		if not between_machines:
			_tree(Vector3(x, _height(x, z), z), zone_color, rng.randf_range(0.7, 1.5))
			if i % 4 == 0:
				_rock(Vector3(x + rng.randf_range(-1.2, 1.2), _height(x, z) + 0.08, z + rng.randf_range(-1.2, 1.2)), rng.randf_range(0.28, 0.72), Color(0.16, 0.17, 0.15))

	# Damaged wetland vegetation stays on land, never in the river.
	for i in range(65):
		var x := rng.randf_range(-17.0, 17.0)
		var z := rng.randf_range(-25.0, -3.0)
		if absf(x) < 5.7:
			continue
		# Remove the brown plant-like vegetation from both sides of the machine route.
		if x > 2.0 and x < 18.0 and z > -34.0 and z < 16.0:
			continue
		# Keep the same brown plant-like vegetation away from the Unstable Hillside machine.
		if Vector2(x, z).distance_to(Vector2(-9.0, -18.0)) < 7.0:
			continue
		# Keep the area around Elder Rowan clear of the same brown plant-like vegetation.
		if Vector2(x, z).distance_to(Vector2(-16.0, -10.0)) < 7.5:
			continue
		_plant(Vector3(x, _height(x, z) + 0.05, z), false)

func _make_grass() -> void:
	# Scatter grass across the whole valley instead of clustering it in one wetland patch.
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 991
	for i in range(420):
		var x := rng.randf_range(-73.0, 73.0)
		var z := rng.randf_range(-73.0, 73.0)
		# Leave the river channel, bridge approach and dense landmark areas readable.
		if (absf(x) < 5.7 and z > -62.0 and z < 54.0) or (absf(x) < 8.0 and z > 43.0 and z < 51.0):
			continue
		if absf(x) < 18.0 and z < -56.0:
			continue
		var grass := Node3D.new()
		grass.name = "GrassTuft_%03d" % i
		grass.position = Vector3(x, _height(x, z) + 0.03, z)
		grass.rotation.y = rng.randf_range(0.0, TAU)
		var blade_color := Color(0.05, 0.24, 0.07).lightened(rng.randf_range(0.0, 0.22))
		for blade_index in range(3):
			var blade := MeshInstance3D.new()
			var bm := PrismMesh.new()
			bm.size = Vector3(0.07, rng.randf_range(0.38, 0.68), 0.05)
			blade.mesh = bm
			blade.position = Vector3(rng.randf_range(-0.16, 0.16), bm.size.y * 0.5, rng.randf_range(-0.12, 0.12))
			blade.rotation_degrees = Vector3(rng.randf_range(-8.0, 8.0), float(blade_index) * 60.0, rng.randf_range(-12.0, 12.0))
			blade.material_override = _mat(blade_color)
			grass.add_child(blade)
		add_child(grass)

func _tree(pos: Vector3, color: Color, scale_factor: float) -> Node3D:
	# Final safety check: no tree may be created inside a house footprint.
	for house_pos in [Vector3(-13, 0, 49), Vector3(-7, 0, 57), Vector3(9, 0, 51), Vector3(14, 0, 42)]:
		if Vector2(pos.x, pos.z).distance_to(Vector2(house_pos.x, house_pos.z)) < 4.2:
			return null
	var tree := Node3D.new()
	tree.position = pos
	tree.rotation.y = randf_range(0.0, TAU)
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.1
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.55
	trunk.material_override = _mat(Color(0.23, 0.16, 0.11))
	tree.add_child(trunk)
	for data in [[Vector3(0, 3.15, 0), 1.35], [Vector3(-0.62, 3.65, 0.18), 0.92], [Vector3(0.64, 3.72, -0.12), 0.88]]:
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = float(data[1])
		crown.mesh = crown_mesh
		crown.position = data[0]
		crown.material_override = _mat(color.lightened(0.04))
		tree.add_child(crown)

	var body := StaticBody3D.new()
	body.name = "TreeCollision"
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.42
	shape.height = 3.1
	collision.shape = shape
	collision.position.y = 1.55
	body.add_child(collision)
	tree.add_child(body)
	return tree

func _rock(pos: Vector3, radius: float, color: Color) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.35
	rock.mesh = mesh
	rock.position = pos
	rock.scale = Vector3(1.2, 0.65, 0.9)
	rock.rotation.y = randf_range(0.0, TAU)
	rock.material_override = _mat(color)
	add_child(rock)

	var body := StaticBody3D.new()
	body.name = "RockCollision"
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius * 0.95
	collision.shape = shape
	collision.position = pos + Vector3(0.0, -radius * 0.12, 0.0)
	collision.scale = Vector3(1.2, 0.65, 0.9)
	body.add_child(collision)
	add_child(body)

func _plant(pos: Vector3, healthy: bool) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	add_child(node)
	var stem := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.07
	cm.height = randf_range(0.35, 0.9)
	stem.mesh = cm
	stem.position.y = cm.height * 0.5
	stem.material_override = _mat(Color(0.23, 0.48, 0.24) if healthy else Color(0.36, 0.34, 0.25))
	node.add_child(stem)
	var flower := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.16
	flower.mesh = fm
	flower.position.y = cm.height
	flower.material_override = _mat(Color(0.92, 0.78, 0.43) if healthy else Color(0.43, 0.40, 0.32))
	node.add_child(flower)
	return node

func _make_player() -> void:
	player = PLAYER_SCRIPT.new()
	var spawn_x := -23.0
	var spawn_z := 58.0
	player.position = Vector3(spawn_x, _height(spawn_x, spawn_z) + 1.0, spawn_z)
	player.set("game_root", self)
	add_child(player)

func _make_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUDLayer"
	add_child(hud_layer)
	var layer: CanvasLayer = hud_layer
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	panel.custom_minimum_size = Vector2(510, 112)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	objective = Label.new()
	objective.add_theme_font_size_override("font_size", 20)
	objective.text = "AFTER THE FLOOD"
	vb.add_child(objective)
	subtitle = Label.new()
	subtitle.text = "A World That Learns to Rise"
	vb.add_child(subtitle)
	var stats := Label.new()
	stats.name = "ResilienceStats"
	stats.text = "ECO 0  |  FOOD 0  |  INFRA 0  |  COMMUNITY 0"
	stats.add_theme_font_size_override("font_size", 13)
	vb.add_child(stats)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.055, 0.06, 0.86)
	panel_style.border_color = Color(0.34, 0.55, 0.49, 0.55)
	panel_style.set_border_width_all(1)
	panel_style.corner_radius_top_left = 12
	panel_style.corner_radius_top_right = 12
	panel_style.corner_radius_bottom_left = 12
	panel_style.corner_radius_bottom_right = 12
	panel_style.content_margin_left = 16.0
	panel_style.content_margin_right = 16.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)
	prompt = Label.new()
	prompt.anchor_left = 0.5
	prompt.anchor_right = 0.5
	prompt.anchor_top = 0.80
	prompt.anchor_bottom = 0.80
	prompt.offset_left = -300
	prompt.offset_right = 300
	prompt.offset_bottom = 42
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 21)
	layer.add_child(prompt)
	var controls := Label.new()
	controls.text = "WASD Move  •  SHIFT Run  •  SPACE Jump  •  Mouse Orbit  •  E Interact  •  F Scan  •  Q Memory Seed  •  J Journal  •  F5 Save  •  F9 Load  •  ESC Mouse"
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_left = 16
	controls.offset_right = -16
	controls.offset_top = -34
	controls.offset_bottom = -8
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 13)
	layer.add_child(controls)
	journal_panel = PanelContainer.new()
	journal_panel.anchor_left = 0.5
	journal_panel.anchor_right = 0.5
	journal_panel.anchor_top = 0.5
	journal_panel.anchor_bottom = 0.5
	journal_panel.offset_left = -270
	journal_panel.offset_right = 270
	journal_panel.offset_top = -190
	journal_panel.offset_bottom = 190
	journal_panel.visible = false
	var journal_box := VBoxContainer.new()
	journal_panel.add_child(journal_box)
	var journal_title := Label.new()
	journal_title.text = "FIELD JOURNAL  •  THE VALLEY'S RESILIENCE"
	journal_title.add_theme_font_size_override("font_size", 22)
	journal_box.add_child(journal_title)
	journal_text = Label.new()
	journal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal_text.text = "Wetlands slow and store floodwater. Diverse crops reduce the chance that one disease or weather event destroys every harvest. Tree roots help hold soil on slopes. Prepared communities use warnings, safe routes and shared supplies.\n\nThese are simplified learning models, not engineering advice or flood predictions."
	journal_box.add_child(journal_text)
	layer.add_child(journal_panel)

func _process(delta: float) -> void:
	if repair_active:
		repair_time_left = maxf(0.0, repair_time_left - delta)
		if is_instance_valid(repair_timer_label):
			repair_timer_label.text = "TIME: %02d" % int(ceil(repair_time_left))
		if repair_time_left <= 0.0:
			_finish_repair_minigame(false, true)
	if not is_instance_valid(player): return
	if not game_started:
		if is_instance_valid(direction_arrow): direction_arrow.visible = false
		return
	_update_direction_arrow()
	var near := _nearest()
	if journal_open:
		prompt.text = "J  •  Close field journal"
	elif near != "":
		prompt.text = "E  •  " + near
	else:
		prompt.text = ""
	if memory:
		subtitle.text = "MEMORY SEED: old channels, roots and paths shimmer in the landscape."
	elif scanner:
		subtitle.text = "FIELD SCANNER: inspect damaged systems and restoration clues."
	else:
		subtitle.text = message
	var stats_label := get_node_or_null("CanvasLayer/PanelContainer/VBoxContainer/ResilienceStats")
	if stats_label is Label:
		stats_label.text = "ECO %d  |  FOOD %d  |  INFRA %d  |  COMMUNITY %d" % [ecological_health, food_security, infrastructure_resilience, community_resilience]

func _update_direction_arrow() -> void:
	if not is_instance_valid(direction_arrow) or not is_instance_valid(player): return
	var target := _current_quest_target()
	if target == null:
		direction_arrow.visible = false
		return
	var flat := target.global_position - player.global_position
	flat.y = 0.0
	if flat.length() < 0.5:
		direction_arrow.visible = false
		return
	direction_arrow.visible = true
	direction_arrow.global_position = player.global_position + Vector3(0, 3.0, 0)
	direction_arrow.look_at(direction_arrow.global_position + flat.normalized(), Vector3.UP)

func _current_quest_target() -> Node3D:
	if quest_stage >= QUESTS.size(): return null
	var kinds := ["mira", "crop_beds", "noah", "generator", "rowan", "hillside", "lena", "wetland", "beacon", "storm_console"]
	if quest_stage >= kinds.size(): return null
	var wanted: String = kinds[quest_stage]
	for node in interactables:
		if is_instance_valid(node) and str(node.get_meta("kind")) == wanted:
			return node
	return null

func _nearest() -> String:
	var best := 4.8
	var found := ""
	for node in interactables:
		if is_instance_valid(node):
			var distance := player.global_position.distance_to(node.global_position)
			if distance < best:
				best = distance
				found = str(node.get_meta("label"))
	return found

func try_interact() -> void:
	if journal_open: return
	var best := 4.8
	var target: Node3D
	for node in interactables:
		if is_instance_valid(node):
			var distance := player.global_position.distance_to(node.global_position)
			if distance < best:
				best = distance
				target = node
	if target == null:
		message = "Follow the journal objective and explore the valley."
		return
	var kind := str(target.get_meta("kind"))
	match kind:
		"mira":
			if quest_stage == 0:
				message = "Mira: The flood ruined our single-crop fields. Help me plant a mix of hardy local seeds. Diversity gives the harvest a better chance."
				quest_stage = 1
				_update_objective()
			else:
				message = "Mira: A varied harvest gives our village more ways to recover."
		"crop_beds":
			if quest_stage == 1:
				_complete_quest_step("Mira's seed beds are thriving. Mixed crops make the food supply less fragile.", 1, 2, 0, 1)
				_restore_crop_beds(target)
			else: message = "The seed beds are part of Mira's crop-diversity project."
		"noah":
			if quest_stage == 2:
				message = "Noah: My workshop pump is broken. Repairing it will help us move and store water when the next storm comes."
				quest_stage = 3
				_update_objective()
			else: message = "Noah: Good systems are built from what we learn when things fail."
		"generator":
			if quest_stage == 3:
				_start_repair_minigame(target)
			else: message = "The workshop generator needs Noah's repair plan first."
		"rowan":
			if quest_stage == 4:
				message = "Rowan: The hillside is slipping. Traditional stonework helps, but roots bind the soil. Plant native trees above the path."
				quest_stage = 5
				_update_objective()
			else: message = "Rowan: We rebuild stronger when we combine local knowledge with new ideas."
		"hillside":
			if quest_stage == 5:
				_start_repair_minigame(target)
			else: message = "The hillside needs a living root network to hold the soil."
		"lena":
			if quest_stage == 6:
				message = "Lena: Wetlands are living filters. Restore the plants and shallow pools so the valley can slow and clean runoff."
				quest_stage = 7
				_update_objective()
			else: message = "Lena: Every part of an ecosystem supports another."
		"wetland":
			if quest_stage == 7:
				_start_repair_minigame(target)
			else: message = "The wetland filter needs Lena's guidance before it can be restored."
		"beacon":
			if quest_stage == 8:
				_start_repair_minigame(target)
			else: message = "The observatory can warn the valley when danger is approaching."
		"storm_console":
			if quest_stage == 9 and not storm_started:
				_start_last_storm()
			elif storm_finished:
				message = ending_title + ": " + ending_body
			else:
				message = "Complete the four community projects and activate the warning beacon first."
		_:
			message = "There is nothing more to do here right now."

func _start_repair_minigame(target: Node3D) -> void:
	if repair_active or target == null:
		return
	repair_active = true
	repair_target = target
	repair_step = 0
	repair_sequence.clear()
	repair_time_limit = _repair_time_limit(str(target.get_meta("kind")))
	repair_time_left = repair_time_limit
	_make_repair_panel()
	if is_instance_valid(player):
		player.set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	message = "Repair started. Watch the timer — no penalty for wrong moves, but time matters."

func _make_repair_panel() -> void:
	if is_instance_valid(repair_panel):
		repair_panel.queue_free()
	repair_panel = PanelContainer.new()
	repair_panel.name = "RepairMinigame"
	repair_panel.set_anchors_preset(Control.PRESET_CENTER)
	repair_panel.position = Vector2(-380, -230)
	repair_panel.size = Vector2(760, 460)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.055, 0.065, 0.98)
	style.border_color = Color(0.30, 0.78, 0.62, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	repair_panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	repair_panel.add_child(box)

	var kind := str(repair_target.get_meta("kind")) if is_instance_valid(repair_target) else ""
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)

	var instruction := Label.new()
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instruction.add_theme_font_size_override("font_size", 18)
	box.add_child(instruction)

	repair_timer_label = Label.new()
	repair_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	repair_timer_label.add_theme_font_size_override("font_size", 26)
	repair_timer_label.text = "TIME: %02d" % int(ceil(repair_time_left))
	box.add_child(repair_timer_label)

	match kind:
		"generator":
			title.text = "WORKSHOP GENERATOR — WIRE SEQUENCE"
			instruction.text = "Connect the generator in the correct order. Follow the numbers from the power source to the motor."
			_make_sequence_game(box, 4)
		"hillside":
			title.text = "UNSTABLE HILLSIDE — SUPPORT ORDER"
			instruction.text = "Place the supports from the lowest number to the highest number. One mistake resets the puzzle."
			_make_sequence_game(box, 5)
		"wetland":
			title.text = "WETLAND FILTER — WATER VALVES"
			instruction.text = "Rotate every valve until all three arrows point UP. You have a short challenge timer."
			_make_valve_game(box)
		"beacon":
			title.text = "WARNING BEACON — SIGNAL PATTERN"
			instruction.text = "Repeat the signal pattern shown below. This is the hardest repair challenge."
			_make_memory_game(box)
		_:
			title.text = "MACHINE REPAIR"
			instruction.text = "Complete the repair puzzle before the timer reaches zero."
			_make_sequence_game(box, 4)

	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.custom_minimum_size = Vector2(180, 45)
	cancel.pressed.connect(_cancel_repair_minigame)
	box.add_child(cancel)
	hud_layer.add_child(repair_panel)

func _repair_time_limit(kind: String) -> float:
	match kind:
		"generator": return 35.0
		"hillside": return 25.0
		"wetland": return 30.0
		"beacon": return 20.0
		_: return 30.0

func _make_sequence_game(box: VBoxContainer, count: int) -> void:
	repair_sequence.clear()
	for i in range(count):
		repair_sequence.append(i)
	# Make a slightly harder order without any time pressure.
	if count == 4:
		repair_sequence = [2, 0, 3, 1]
	elif count == 5:
		repair_sequence = [3, 1, 4, 0, 2]
	repair_step = 0
	var hint := Label.new()
	hint.text = "Target order: " + _sequence_text(repair_sequence)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20)
	box.add_child(hint)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for i in range(count):
		var button := Button.new()
		button.text = str(i + 1)
		button.custom_minimum_size = Vector2(105, 72)
		button.add_theme_font_size_override("font_size", 25)
		button.pressed.connect(_repair_sequence_pressed.bind(i))
		row.add_child(button)
	box.add_child(row)

func _sequence_text(values: Array[int]) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(value + 1))
	return " → ".join(parts)

func _repair_sequence_pressed(index: int) -> void:
	if not repair_active or repair_sequence.is_empty():
		return
	if index == repair_sequence[repair_step]:
		repair_step += 1
		if repair_step >= repair_sequence.size():
			_finish_repair_minigame(true)
		else:
			message = "Correct. Continue the repair sequence."
	else:
		repair_step = 0
		message = "Wrong connection. The machine reset — try again."

func _make_valve_game(box: VBoxContainer) -> void:
	var valve_states: Array[int] = [1, 2, 3]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	for i in range(3):
		var button := Button.new()
		button.name = "Valve%d" % i
		button.text = _valve_symbol(valve_states[i])
		button.set_meta("state", valve_states[i])
		button.custom_minimum_size = Vector2(150, 100)
		button.add_theme_font_size_override("font_size", 38)
		button.pressed.connect(_valve_pressed.bind(button, i))
		row.add_child(button)
	box.add_child(row)
	var state_label := Label.new()
	state_label.name = "ValveState"
	state_label.text = "Each valve has 4 positions. Click a valve to rotate it."
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(state_label)

func _valve_symbol(state: int) -> String:
	match state:
		0: return "↑"
		1: return "→"
		2: return "↓"
		_: return "←"

func _valve_pressed(button: Button, index: int) -> void:
	if not repair_active:
		return
	var state := int(button.get_meta("state", index + 1))
	state = (state + 1) % 4
	button.set_meta("state", state)
	button.text = _valve_symbol(state)
	var all_up := true
	for child in button.get_parent().get_children():
		if child is Button:
			var child_state := int(child.get_meta("state", 0))
			if child_state != 0:
				all_up = false
	if all_up:
		_finish_repair_minigame(true)

func _make_memory_game(box: VBoxContainer) -> void:
	repair_sequence = [2, 0, 3, 1]
	repair_step = 0
	var pattern := Label.new()
	pattern.text = "SIGNAL: 3  →  1  →  4  →  2"
	pattern.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pattern.add_theme_font_size_override("font_size", 25)
	box.add_child(pattern)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for i in range(4):
		var button := Button.new()
		button.text = ["●", "■", "▲", "◆"][i]
		button.custom_minimum_size = Vector2(110, 85)
		button.add_theme_font_size_override("font_size", 30)
		button.pressed.connect(_repair_sequence_pressed.bind(i))
		row.add_child(button)
	box.add_child(row)

func _cancel_repair_minigame() -> void:
	_finish_repair_minigame(false, false)

func _finish_repair_minigame(success: bool, timed_out: bool = false) -> void:
	var target := repair_target
	repair_active = false
	repair_target = null
	repair_time_left = 0.0
	repair_time_limit = 0.0
	repair_timer_label = null
	if is_instance_valid(repair_panel):
		repair_panel.queue_free()
	repair_panel = null
	if is_instance_valid(player):
		player.set_physics_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not success:
		if timed_out:
			message = "Time is up! The machine was not damaged. Press E to try the repair again."
		else:
			message = "Repair cancelled. Press E at the machine to try again."
		return
	if target == null:
		return
	var kind := str(target.get_meta("kind"))
	match kind:
		"generator":
			_complete_quest_step("The workshop is running again. The village can maintain pumps and emergency supplies.", 0, 0, 2, 1)
			_set_object_active(target, Color(0.35, 0.82, 0.65))
		"hillside":
			_complete_quest_step("Native trees now anchor the slope. Their roots help reduce soil loss.", 2, 0, 1, 0)
			_restore_hillside(target)
		"wetland":
			_complete_quest_step("The wetland filter is alive again. Wetlands can store water and provide habitat.", 2, 0, 0, 1)
			_restore_wetland(target)
		"beacon":
			_complete_quest_step("The warning beacon is active. Early warnings give people time to prepare and reach safer ground.", 0, 0, 2, 2)
			_set_object_active(target, Color(0.25, 0.85, 1.0))
		_:
			message = "The repair is complete."

func _complete_quest_step(text_line: String, eco: int, food: int, infra: int, community: int) -> void:
	message = text_line
	ecological_health += eco
	food_security += food
	infrastructure_resilience += infra
	community_resilience += community
	quest_stage += 1
	_update_objective()

func _update_objective() -> void:
	if objective == null: return
	if quest_stage < QUESTS.size():
		objective.text = "AFTER THE FLOOD  |  %s" % QUESTS[quest_stage]
	else:
		objective.text = "AFTER THE FLOOD  |  THE VALLEY IS READY"

func _restore_crop_beds(target: Node3D) -> void:
	for child in target.get_children():
		if child is MeshInstance3D:
			child.material_override = _mat(Color(0.36, 0.55, 0.25))
		for i in range(7):
			var crop := _plant(target.global_position + Vector3(randf_range(-2.8, 2.8), 0.05, randf_range(-1.2, 1.2)), true)
			crop.scale = Vector3.ONE * 0.8

func _restore_hillside(target: Node3D) -> void:
	for i in range(18):
		var x := target.global_position.x + randf_range(-8.0, 8.0)
		var z := target.global_position.z + randf_range(-6.0, 6.0)
		_tree(Vector3(x, _height(x, z), z), Color(0.07, 0.25, 0.10), randf_range(0.55, 0.9))
	_set_object_active(target, Color(0.35, 0.68, 0.38))

func _restore_wetland(target: Node3D) -> void:
	for plant in plants:
		if is_instance_valid(plant) and plant.global_position.z < 1.0 and plant.global_position.z > -29.0:
			plant.queue_free()
	plants.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 777
	for i in range(110):
		var x := rng.randf_range(-19.0, 19.0)
		var z := rng.randf_range(-28.0, -2.0)
		# Never place vegetation inside the river channel.
		if absf(x) < 5.7:
			continue
		plants.append(_plant(Vector3(x, _height(x, z) + 0.05, z), true))
	_set_object_active(target, Color(0.25, 0.72, 0.48))

func _set_object_active(target: Node3D, color: Color) -> void:
	for child in target.get_children():
		if child is MeshInstance3D:
			if child.name == "BeaconWhiteBeam":
				var beam_material := child.material_override as StandardMaterial3D
				if beam_material:
					beam_material.albedo_color = Color(1.0, 1.0, 1.0, 0.78)
					beam_material.emission_enabled = true
					beam_material.emission = Color(1.0, 1.0, 1.0)
					beam_material.emission_energy_multiplier = 6.0
				continue
			var material := _mat(color)
			material.emission_enabled = true
			material.emission = color * 0.22
			child.material_override = material
		if child is SpotLight3D and child.name == "BeaconSkyLight":
			child.light_energy = 14.0
			child.light_color = Color(1.0, 1.0, 1.0)

func _start_last_storm() -> void:
	storm_started = true
	message = "THE LAST STORM: The valley is tested. Watch how the systems you restored work together."
	objective.text = "THE LAST STORM  |  RESILIENCE TEST IN PROGRESS"
	var timer := get_tree().create_timer(5.0)
	timer.timeout.connect(_finish_last_storm)

func _finish_last_storm() -> void:
	storm_finished = true
	var total := ecological_health + food_security + infrastructure_resilience + community_resilience
	if total >= 12:
		ending_title = "A STRONGER TOMORROW"
		ending_body = "The wetlands held water, crops survived, the slope stayed rooted and the warning system gave people time. The valley is changed—and more prepared."
	elif total >= 8:
		ending_title = "THE ROAD AHEAD"
		ending_body = "The community protected what it could. Some damage remains, but people now have knowledge and systems to keep rebuilding together."
	else:
		ending_title = "NOT THE END"
		ending_body = "The storm exposed unfinished work. The valley is hurt, not defeated. Recovery continues through shared effort."
	message = ending_title + " — " + ending_body
	objective.text = "THE END  |  " + ending_title
	_show_ending_cinematic()

func _show_ending_cinematic() -> void:
	if not is_instance_valid(hud_layer):
		push_error("HUD layer is missing; cannot display the ending screen.")
		return

	# Freeze gameplay and release the mouse while the ending is on screen.
	if is_instance_valid(player):
		player.set_physics_process(false)
		player.set_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var overlay := Control.new()
	overlay.name = "EndingCinematic"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.modulate = Color(1, 1, 1, 0)
	hud_layer.add_child(overlay)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.055, 0.065, 0.94)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(680, 0)
	content.add_theme_constant_override("separation", 18)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(content)

	var overline := Label.new()
	overline.text = "AFTER THE FLOOD  •  A WORLD THAT LEARNS TO RISE"
	overline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overline.add_theme_font_size_override("font_size", 15)
	overline.add_theme_color_override("font_color", Color(0.63, 0.82, 0.75))
	content.add_child(overline)

	var title := Label.new()
	title.text = ending_title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	content.add_child(title)

	var story := Label.new()
	story.text = ending_body + "\n\nThe valley does not return to what it was. It learns to rise."
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 19)
	story.add_theme_color_override("font_color", Color(0.91, 0.94, 0.88))
	content.add_child(story)

	var divider := HSeparator.new()
	content.add_child(divider)

	var credits := Label.new()
	credits.text = "THANK YOU FOR HELPING THE VALLEY BEGIN AGAIN\n\nAFTER THE FLOOD\nCreated with Godot 4\nA game about resilience, restoration and community"
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.add_theme_font_size_override("font_size", 14)
	credits.add_theme_color_override("font_color", Color(0.68, 0.77, 0.74))
	content.add_child(credits)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	content.add_child(buttons)

	var replay := Button.new()
	replay.text = "PLAY AGAIN"
	replay.custom_minimum_size = Vector2(190, 48)
	replay.pressed.connect(_restart_game)
	buttons.add_child(replay)

	var explore := Button.new()
	explore.text = "EXPLORE THE VALLEY"
	explore.custom_minimum_size = Vector2(220, 48)
	explore.pressed.connect(_continue_exploring)
	buttons.add_child(explore)

	var fade := create_tween()
	fade.tween_property(overlay, "modulate:a", 1.0, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _restart_game() -> void:
	get_tree().reload_current_scene()

func _continue_exploring() -> void:
	var ending_screen := hud_layer.get_node_or_null("EndingCinematic")
	if is_instance_valid(ending_screen):
		ending_screen.queue_free()
	storm_finished = true
	if is_instance_valid(player):
		player.set_process(true)
		player.set_physics_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	message = "The valley is still growing. Explore the places you helped restore."
	if is_instance_valid(objective):
		objective.text = "AFTER THE FLOOD  |  EXPLORE YOUR RESTORED VALLEY"

func toggle_scanner() -> void:
	scanner = not scanner
	memory = false
	if scanner:
		message = "Scanner: highlighted landmarks mark damaged systems and restoration tasks."
		_set_all_interactable_glow(Color(0.2, 0.8, 1.0))
	else:
		_set_all_interactable_glow(Color(0.16, 0.18, 0.17))

func activate_memory_seed() -> void:
	memory = not memory
	scanner = false
	if memory:
		message = "Memory Seed: traces of the old valley reveal channels, tree lines and wetland pools."
		_set_all_interactable_glow(Color(0.72, 0.58, 1.0))
	else:
		_set_all_interactable_glow(Color(0.16, 0.18, 0.17))

func _set_all_interactable_glow(color: Color) -> void:
	for node in interactables:
		if is_instance_valid(node):
			for child in node.get_children():
				if child is MeshInstance3D:
					var material := _mat(color)
					material.emission_enabled = true
					material.emission = color * 0.35
					child.material_override = material

func toggle_journal() -> void:
	journal_open = not journal_open
	journal_panel.visible = journal_open
	if journal_open:
		var objective_line: String = "Complete. Explore the valley."
		if quest_stage < QUESTS.size():
			objective_line = str(QUESTS[quest_stage])
		journal_text.text = "CURRENT OBJECTIVE\n%s\n\nRESILIENCE\nEcological health: %d\nFood security: %d\nInfrastructure: %d\nCommunity: %d\n\nFIELD NOTES\nWetlands slow and store floodwater. Diverse crops reduce the risk of total harvest loss. Tree roots help hold soil on slopes. Food reserves and early warnings buy people time to prepare.\n\nThese are simplified learning models, not engineering advice or flood predictions." % [objective_line, ecological_health, food_security, infrastructure_resilience, community_resilience]


func save_game() -> void:
	var data := {
		"world_seed": world_seed,
		"quest_stage": quest_stage,
		"ecological_health": ecological_health,
		"food_security": food_security,
		"infrastructure_resilience": infrastructure_resilience,
		"community_resilience": community_resilience,
		"player_position": [player.global_position.x, player.global_position.y, player.global_position.z]
	}
	var file := FileAccess.open("user://after_the_flood_save.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		message = "Journey saved. Press F9 to load this save."
	else:
		message = "Save failed: the game could not write to the user data folder."

func load_game() -> void:
	if not FileAccess.file_exists("user://after_the_flood_save.json"):
		message = "No save found yet. Press F5 to save your journey."
		return
	var file := FileAccess.open("user://after_the_flood_save.json", FileAccess.READ)
	if file == null:
		message = "Could not open the save file."
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		message = "Save file is invalid."
		return
	var data: Dictionary = parsed
	quest_stage = clampi(int(data.get("quest_stage", 0)), 0, QUESTS.size())
	ecological_health = int(data.get("ecological_health", 0))
	food_security = int(data.get("food_security", 0))
	infrastructure_resilience = int(data.get("infrastructure_resilience", 0))
	community_resilience = int(data.get("community_resilience", 0))
	var saved_pos: Variant = data.get("player_position", [])
	if saved_pos.size() == 3:
		player.global_position = Vector3(float(saved_pos[0]), float(saved_pos[1]), float(saved_pos[2]))
		player.velocity = Vector3.ZERO
	# Re-apply the visible restoration states for completed milestones.
	if quest_stage > 1:
		var beds := get_node_or_null("crop_beds") as Node3D
		if beds: _restore_crop_beds(beds)
	if quest_stage > 5:
		var slope := get_node_or_null("hillside") as Node3D
		if slope: _restore_hillside(slope)
	if quest_stage > 7:
		var wetland_node := get_node_or_null("wetland") as Node3D
		if wetland_node: _restore_wetland(wetland_node)
	if quest_stage > 8:
		var beacon_node := get_node_or_null("beacon") as Node3D
		if beacon_node: _set_object_active(beacon_node, Color(0.25, 0.85, 1.0))
	_update_objective()
	message = "Journey loaded. Your restoration work has been remembered."

func _box(label: String, size: Vector3, pos: Vector3, mat: Material, with_collision: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = mat
	add_child(instance)
	if with_collision:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		add_child(body)
	return instance

func _box_child(parent: Node3D, label: String, size: Vector3, pos: Vector3, mat: Material, with_collision: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = mat
	parent.add_child(instance)
	if with_collision:
		var body := StaticBody3D.new()
		body.name = label + "_Collision"
		var shape_node := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape_node.shape = box
		shape_node.position = pos
		body.add_child(shape_node)
		parent.add_child(body)
	return instance

func _sphere(label: String, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = mat
	add_child(instance)
	return instance

func _sphere_child(parent: Node3D, label: String, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := SphereMesh.new()
	mesh.radius = radius
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _mat(color)
	parent.add_child(instance)
	return instance

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	return material
