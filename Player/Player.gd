extends CharacterBody3D
class_name Player

@export var curve: Curve3D

## The maximum fan rotation speed that will be set
## when the player's speed is max_forward_speed.
@export var fan_rotation_speed: float = 20.0
@export var player_sensitivity: float = 5.0
@export var acceleration_rate: float = 50.
@export var forward_speed_rate: float = 0.02
@export var max_forward_speed: float = 30.
@export var init_forward_speed: float = 10.

signal died


var local_position: Vector2 = Vector2.ZERO
var local_velocity: Vector2 = Vector2.ZERO
var forward_speed: float = init_forward_speed
var progress: float = 0

func _ready() -> void:
    pass

func _physics_process(delta: float) -> void:
    var input_dir := Input.get_vector("move_left", "move_right", "move_down", "move_up").normalized()
    
    var local_acceleration: Vector2 = Vector2.ZERO
    if input_dir:
        local_acceleration.x = input_dir.x * player_sensitivity
        local_acceleration.y = input_dir.y * player_sensitivity
    local_velocity = local_velocity.move_toward(
        local_acceleration,
        acceleration_rate * delta
    )
    
    forward_speed = min(
        max_forward_speed,
        forward_speed + delta * forward_speed_rate
    )
    
    local_position = (local_position + local_velocity * delta).clamp(
        Vector2(-1, -1),
        Vector2(1, 1)
    )
    progress = progress + delta * forward_speed
    var progress_wrap = fmod(progress, curve.get_baked_length())
    var curve_transform = curve.sample_baked_with_rotation(progress_wrap)
    rotation = curve_transform.basis.get_euler()
    
    var current_position = position
    var target_position = curve_transform * Vector3(local_position.x, local_position.y, 0)
    var motion = target_position - current_position

    var collision = move_and_collide(motion)
    _on_collision(collision)


# NOTE: To make sure that died is emitted one time--to avoid race conditions
var is_dead: bool = false
func _on_collision(collision: KinematicCollision3D):
    if is_dead or not collision:
        return
    var collider: Node = collision.get_collider() as Node
    if collider.is_in_group("obstacle"):
        is_dead = true
        died.emit()


func _process(delta: float) -> void:
    var rotation_speed = (forward_speed / max_forward_speed) * fan_rotation_speed
    $Submarine/Fan.rotate_x(delta * rotation_speed)
