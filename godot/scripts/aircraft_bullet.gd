extends Area3D
class_name WbmAircraftBullet

static var active_count := 0
const MAX_ACTIVE := 180
var _counted_active := false
var _ray_query: PhysicsRayQueryParameters3D

@export var speed := 150.0
@export var damage := 8.0
@export var lifetime := 3.0
var team := 0
var direction := Vector3.FORWARD
var _age := 0.0

func _ready() -> void:
	active_count += 1
	_counted_active = true
	team = int(get_meta("team", 0))
	direction = get_meta("direction", Vector3.FORWARD)
	body_entered.connect(_on_body_entered)
	_ray_query = PhysicsRayQueryParameters3D.create(global_position, global_position)
	_ray_query.collide_with_areas = false
	_ray_query.collide_with_bodies = true
	_ray_query.exclude = [get_rid()]

func _exit_tree() -> void:
	if _counted_active:
		active_count = maxi(0, active_count - 1)
		_counted_active = false

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	var start := global_position
	var finish := start + direction.normalized() * speed * delta
	_ray_query.from = start
	_ray_query.to = finish
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_ray_query)
	if not hit.is_empty():
		var target: Node = hit.get("collider") as Node
		if is_instance_valid(target) and target.has_method("apply_damage"):
			target.apply_damage(damage, team, hit.get("position", finish))
		var audio := get_tree().get_first_node_in_group("wbm_audio_manager")
		if audio:
			audio.play_event("impact", hit.get("position", finish), -11.0)
		queue_free()
	else:
		global_position = finish

func _on_body_entered(body: Node3D) -> void:
	if body.has_method("apply_damage"):
		body.apply_damage(damage, team, global_position)
	queue_free()
