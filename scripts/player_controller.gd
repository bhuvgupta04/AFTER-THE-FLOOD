extends CharacterBody3D
class_name AriController

@export var walk_speed := 6.0
@export var run_speed := 9.0
@export var acceleration := 18.0
@export var jump_velocity := 5.8
@export var mouse_sensitivity := 0.0025

var camera_pivot: Node3D
var spring_arm: SpringArm3D
var game_root: Node
var gravity := 18.0
var jump_was_down := false
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var body_root: Node3D
var walk_cycle := 0.0

func _ready() -> void:
	_build_character()
	_build_camera()
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48.0)

func _build_character() -> void:
	body_root = Node3D.new()
	body_root.name = "AriVisual"
	add_child(body_root)
	# Stylized survivor character: torso, legs, boots, arms, hair and backpack.
	var torso := MeshInstance3D.new()
	var torso_mesh := BoxMesh.new()
	torso_mesh.size = Vector3(0.72, 0.82, 0.44)
	torso.mesh = torso_mesh
	torso.position.y = 1.12
	torso.material_override = _mat(Color(0.05, 0.16, 0.19))
	body_root.add_child(torso)

	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := CapsuleMesh.new()
		lm.radius = 0.14
		lm.height = 0.72
		leg.mesh = lm
		leg.position = Vector3(side * 0.19, 0.54, 0)
		leg.material_override = _mat(Color(0.09, 0.11, 0.13))
		body_root.add_child(leg)
		if side < 0.0: left_leg = leg
		else: right_leg = leg
		var boot := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.27, 0.18, 0.42)
		boot.mesh = bm
		boot.position = Vector3(side * 0.19, 0.18, -0.035)
		boot.material_override = _mat(Color(0.04, 0.05, 0.045))
		body_root.add_child(boot)

	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var am := CapsuleMesh.new()
		am.radius = 0.11
		am.height = 0.72
		arm.mesh = am
		arm.position = Vector3(side * 0.49, 1.15, 0)
		arm.rotation.z = side * deg_to_rad(8.0)
		arm.material_override = _mat(Color(0.04, 0.13, 0.15))
		body_root.add_child(arm)
		if side < 0.0: left_arm = arm
		else: right_arm = arm

	var neck := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.12
	nm.bottom_radius = 0.12
	nm.height = 0.18
	neck.mesh = nm
	neck.position.y = 1.62
	neck.material_override = _mat(Color(0.58, 0.38, 0.25))
	body_root.add_child(neck)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.31
	head_mesh.height = 0.62
	head.mesh = head_mesh
	head.position.y = 1.91
	head.material_override = _mat(Color(0.58, 0.38, 0.25))
	body_root.add_child(head)

	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.33
	hair_mesh.height = 0.66
	hair.mesh = hair_mesh
	hair.position = Vector3(0, 2.10, 0.045)
	hair.scale = Vector3(1.0, 0.42, 1.0)
	hair.material_override = _mat(Color(0.035, 0.022, 0.015))
	body_root.add_child(hair)

	# Facial features are mounted directly on the main head sphere.

	var visor := MeshInstance3D.new()
	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.40, 0.045, 0.025)
	visor.mesh = visor_mesh
	visor.position = Vector3(0, 2.105, -0.275)
	visor.material_override = _mat(Color(0.025, 0.065, 0.075))
	body_root.add_child(visor)

	for side in [-1.0, 1.0]:
		var eye_white := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.038
		eye_mesh.height = 0.050
		eye_white.mesh = eye_mesh
		eye_white.scale = Vector3(1.0, 0.82, 0.32)
		eye_white.position = Vector3(side * 0.095, 1.965, -0.307)
		eye_white.material_override = _mat(Color(0.82, 0.82, 0.74))
		body_root.add_child(eye_white)

		var pupil := MeshInstance3D.new()
		var pupil_mesh := SphereMesh.new()
		pupil_mesh.radius = 0.015
		pupil_mesh.height = 0.030
		pupil.mesh = pupil_mesh
		pupil.scale = Vector3(1.0, 0.85, 0.25)
		pupil.position = Vector3(side * 0.095, 1.965, -0.325)
		pupil.material_override = _mat(Color(0.018, 0.012, 0.01))
		body_root.add_child(pupil)

		var brow := MeshInstance3D.new()
		var brow_mesh := BoxMesh.new()
		brow_mesh.size = Vector3(0.115, 0.018, 0.018)
		brow.mesh = brow_mesh
		brow.position = Vector3(side * 0.095, 2.035, -0.286)
		brow.rotation.z = side * deg_to_rad(4.0)
		brow.material_override = _mat(Color(0.045, 0.025, 0.018))
		body_root.add_child(brow)

	var nose := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.022
	nose_mesh.height = 0.044
	nose.mesh = nose_mesh
	nose.scale = Vector3(1.0, 0.90, 0.30)
	nose.position = Vector3(0, 1.915, -0.309)
	nose.material_override = _mat(Color(0.66, 0.43, 0.29))
	body_root.add_child(nose)

	var mouth := MeshInstance3D.new()
	var mouth_mesh := BoxMesh.new()
	mouth_mesh.size = Vector3(0.09, 0.012, 0.010)
	mouth.mesh = mouth_mesh
	mouth.position = Vector3(0, 1.845, -0.302)
	mouth.material_override = _mat(Color(0.16, 0.035, 0.03))
	body_root.add_child(mouth)

	var backpack := MeshInstance3D.new()
	var pack_mesh := BoxMesh.new()
	pack_mesh.size = Vector3(0.58, 0.72, 0.24)
	backpack.mesh = pack_mesh
	backpack.position = Vector3(0, 1.12, 0.34)
	backpack.material_override = _mat(Color(0.07, 0.15, 0.10))
	body_root.add_child(backpack)

	var strap := MeshInstance3D.new()
	var strap_mesh := TorusMesh.new()
	strap_mesh.inner_radius = 0.25
	strap_mesh.outer_radius = 0.29
	strap.mesh = strap_mesh
	strap.rotation_degrees.x = 90
	strap.position = Vector3(0, 1.28, -0.02)
	strap.material_override = _mat(Color(0.035, 0.07, 0.07))
	body_root.add_child(strap)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	# Keep camera yaw independent from Ari's body rotation.
	# Otherwise movement turns Ari, which also turns the camera pivot.
	camera_pivot.top_level = true
	camera_pivot.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	add_child(camera_pivot)
	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 6.0
	spring_arm.margin = 0.25
	if not is_instance_valid(camera_pivot):
		push_error("Camera pivot could not be created.")
		return
	camera_pivot.add_child(spring_arm)
	var cam := Camera3D.new()
	cam.current = true
	cam.fov = 68.0
	cam.near = 0.05
	cam.far = 500.0
	if not is_instance_valid(spring_arm):
		push_error("Spring arm could not be created.")
		return
	spring_arm.add_child(cam)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			KEY_E:
				if is_instance_valid(game_root): game_root.call("try_interact")
			KEY_F:
				if is_instance_valid(game_root): game_root.call("toggle_scanner")
			KEY_Q:
				if is_instance_valid(game_root): game_root.call("activate_memory_seed")
			KEY_J:
				if is_instance_valid(game_root): game_root.call("toggle_journal")
			KEY_F5:
				if is_instance_valid(game_root): game_root.call("save_game")
			KEY_F9:
				if is_instance_valid(game_root): game_root.call("load_game")

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotation.y -= event.relative.x * mouse_sensitivity
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * mouse_sensitivity, -0.95, 0.35)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.5
		if Input.is_key_pressed(KEY_SPACE) and not jump_was_down:
			velocity.y = jump_velocity
	jump_was_down = Input.is_key_pressed(KEY_SPACE)
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir.y -= 1.0
	input_dir = input_dir.normalized()
	var forward := -camera_pivot.global_basis.z
	var right := camera_pivot.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_dir.x + forward * input_dir.y).normalized()
	var speed := run_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
	if direction.length() > 0.1:
		# The face is on the character's local -Z side, so rotate -Z toward movement.
		var target_yaw := atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 10.0 * delta)
	move_and_slide()
	_animate_character(delta, direction.length(), speed)
	# Follow Ari's position without inheriting Ari's body rotation.
	camera_pivot.global_position = global_position + Vector3(0.0, 1.55, 0.0)


func _animate_character(delta: float, input_amount: float, speed: float) -> void:
	if body_root == null: return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := horizontal_speed > 0.25 and input_amount > 0.1
	if moving:
		walk_cycle += delta * (7.5 if speed <= walk_speed else 10.5)
	else:
		walk_cycle = lerpf(walk_cycle, 0.0, minf(delta * 7.0, 1.0))
	var swing := sin(walk_cycle) * (0.55 if moving else 0.0)
	var bob := absf(sin(walk_cycle * 2.0)) * (0.055 if moving else 0.012)
	body_root.position.y = lerpf(body_root.position.y, bob, minf(delta * 10.0, 1.0))
	body_root.rotation.z = lerpf(body_root.rotation.z, sin(walk_cycle) * 0.025, minf(delta * 8.0, 1.0))
	if left_leg: left_leg.rotation.x = swing
	if right_leg: right_leg.rotation.x = -swing
	if left_arm: left_arm.rotation.x = -swing * 0.7
	if right_arm: right_arm.rotation.x = swing * 0.7

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material
