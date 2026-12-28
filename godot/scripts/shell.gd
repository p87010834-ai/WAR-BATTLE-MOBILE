extends Area3D
class_name WbmShell

static var active_count := 0
const MAX_ACTIVE := 72
var _counted_active := false

var direction := Vector3.FORWARD
var speed := 55.0
var damage := 28.0
var team := -1
var lifetime := 3.0
var shooter_id := 0
var ray_query: PhysicsRayQueryParameters3D

func _ready() -> void:
	active_count += 1
	_counted_active = true
	direction = get_meta("direction", Vector3.FORWARD).normalized()
	speed = float(get_meta("speed", 55.0))
	damage = float(get_meta("damage", 28.0))
	team = int(get_meta("team", -1))
	shooter_id = int(get_meta("shooter_id", 0))
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	var excluded: Array[RID] = [get_rid()]
	var shooter := instance_from_id(shooter_id)
	if shooter is CollisionObject3D:
		excluded.append(shooter.get_rid())
	ray_query = PhysicsRayQueryParameters3D.create(global_position, global_position)
	ray_query.collide_with_areas = false
	ray_query.collide_with_bodies = true
	ray_query.exclude = excluded

func _exit_tree() -> void:
	if _counted_active:
		active_count = maxi(0, active_count - 1)
		_counted_active = false

func _physics_process(delta: float) -> void:
	var start := global_position
	var finish := start + direction * speed * delta
	ray_query.from = start
	ray_query.to = finish
	var hit := get_world_3d().direct_space_state.intersect_ray(ray_query)
	if not hit.is_empty():
		var body: Object = hit.collider
		if body is Node and body.has_method("apply_damage") and int(body.get("team")) != team:
			body.apply_damage(damage, team, hit.position)
		var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
		if audio:
			audio.play_event("impact", hit.position, -9.0)
		global_position = hit.position
		queue_free()
		return
	global_position = finish
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
