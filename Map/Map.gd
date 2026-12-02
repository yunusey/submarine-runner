@tool
extends Node3D

const obstacle_scene = preload("res://Obstacle/Obstacle.tscn")
const light_scene = preload("res://Tunnel/Light.tscn")

@export var player: Player

@export_range(0, 100, 0.01, "hide_slider") var segment_length: float = 2:
    set(new_segment_length):
        segment_length = new_segment_length
        update_map()
@export_range(0, 100, 0.01, "hide_slider") var padding_length: float = 2:
    set(new_padding_length):
        padding_length = new_padding_length
        update_map()
@export_range(0, 9) var num_obstacles: int = 4:
    set(new_num_obstacles):
        num_obstacles = new_num_obstacles
        update_map()

## Limts the number of segments in the scene at a certain
## instant so that the scene doesn't get bloated.
@export_range(3, 100, 1) var segment_limit: int = 10:
    set(new_segment_limit):
        segment_limit = new_segment_limit
        update_map()

var POSITIONS = [
    Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1),
    Vector2(0, -1), Vector2(0, 0), Vector2(0, 1),
    Vector2(1, -1), Vector2(1, 0), Vector2(1, 1),
]
var segments = []

func _ready() -> void:
    update_map()

func _process(delta: float) -> void:
    if not player:
        return
        
    update_map()

func update_map():
    if not has_node("Tunnel"):
        return
    var curve: Curve3D = $Tunnel/Path3D.curve
    var length = curve.get_baked_length()
    var total_segments = (length - padding_length) / segment_length
    var num_segments := mini(total_segments, segment_limit)
    
    var player_progress := 0
    if is_instance_valid(player):
        player_progress = player.progress
    
    var player_index := maxi(
        floor((player_progress - padding_length) / segment_length),
        0
    )
    var start_index := maxi(0, player_index - 2)
    var end_index := start_index + num_segments
    create_segments(start_index, end_index)

func create_segments(start_index: int, end_index: int) -> void:
    while not segments.is_empty() and segments[0]["index"] < start_index:
        var s = segments.pop_front()
        s["segment"].queue_free()
    while not segments.is_empty() and segments[-1]["index"] >= end_index:
        var s = segments.pop_back()
        s["segment"].queue_free()

    # NOTE: to skip existing obstacles
    var actual_start := start_index
    if not segments.is_empty() and segments[-1]["index"] >= start_index:
        actual_start = segments[-1]["index"] + 1

    for i in range(actual_start, end_index):
        var curve_pos = padding_length + i * segment_length
        print(curve_pos)
        var segment = create_segment(curve_pos)
        segments.append(
            {"index": i, "segment": segment}
        )
        $Segments.add_child(segment)

func create_segment(curve_pos: float) -> Node3D:
    var curve: Curve3D = $Tunnel/Path3D.curve
    var length = curve.get_baked_length()
    var tunnel_size: float = $Tunnel.tunnel_size
    var size := (tunnel_size / 3.)
    var curve_pos_wrap := fmod(curve_pos, length)
    var curve_transform := curve.sample_baked_with_rotation(curve_pos_wrap)
    POSITIONS.shuffle()
    var res_node := Node3D.new()
    for j in range(num_obstacles):
        var local_pos: Vector2 = POSITIONS[j]
        var scaled_pos: Vector2 = size * local_pos
        var obstacle = obstacle_scene.instantiate()
        obstacle.position = curve_transform * Vector3(scaled_pos.x, scaled_pos.y, 0)
        res_node.add_child(obstacle)

    var light = light_scene.instantiate()
    light.position = curve.sample_baked(curve_pos_wrap)
    res_node.add_child(light)
    return res_node
    
