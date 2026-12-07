@tool

extends StaticBody3D
class_name Obstacle

@onready var material: StandardMaterial3D = $Geometry/MeshInstance3D.get_active_material(0)
@onready var tentacle_material: StandardMaterial3D = $Geometry/Tentacles.material_override


@export var tentacle_vertices: int = 3
@export var tentacle_stack_count: int = 10:
    set(new_tentacle_stack_count):
        tentacle_stack_count = new_tentacle_stack_count
        update_tentacles()
@export var tentacle_sector_count: int = 10:
    set(new_tentacle_sector_count):
        tentacle_sector_count = new_tentacle_sector_count
        update_tentacles()
@export var tentacle_height := Vector2(0.1, 1.0):
    set(new_tentacle_height):
        tentacle_height = new_tentacle_height
        update_tentacles()
@export_range(0, 100, 0.1) var rotation_speed: float = 1.0
## Why noise map? I think it's nice to have consistency for the obstacle
## produced if everything is kept same. Also, noise maps are pretty cool!
@export var noise_map: Texture2D


const TENTACLE_HEIGHT: float = 1.
const TENTACLE_RADIUS: float = 0.03
const TENTACLE_VERTICES: int = 5
static var tentacle_mesh: ArrayMesh
static func build_tentacle_mesh() -> void:
    # NOTE: if in editor, rebuild mesh each time so that we can preview
    # what's going on :)
    if tentacle_mesh != null and not Engine.is_editor_hint():
        return

    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var vertices := PackedVector3Array()
    vertices.append(Vector3(0, TENTACLE_HEIGHT, 0))
    for v in range(TENTACLE_VERTICES + 1):
        var theta := float(v) / float(TENTACLE_VERTICES) * 2 * PI
        var pos := TENTACLE_RADIUS * Vector3(cos(theta), 0, sin(theta))
        vertices.append(pos)
    var mesh := ArrayMesh.new()
    st.add_triangle_fan(vertices)
    st.generate_normals()
    st.commit(mesh)
    tentacle_mesh = mesh


var axis: Vector3
var theta: float
func _ready() -> void:
    update_tentacles()
    # Randomize axis direction! I didn't really do some sort of
    # probabilistic analysis of what axes are chosen more though.
    # It's good enough :D
    axis = Vector3(
        randf_range(0.01, 1.0),
        randf_range(0.01, 1.0),
        randf_range(0.01, 1.0)
    ).normalized()

func _process(delta: float) -> void:
    theta += delta * rotation_speed
    transform = Transform3D(Basis(axis, theta), position)

# Huge thanks to https://songho.ca/opengl/gl_sphere.html
func update_tentacles() -> void:
    if not has_node("Geometry/MeshInstance3D"):
        return
    build_tentacle_mesh()
    
    var sphere_mesh: SphereMesh = $Geometry/MeshInstance3D.mesh as SphereMesh
    var radius: float = sphere_mesh.radius

    var tentacles = $Geometry/Tentacles
    var children = tentacles.get_children()
    for child in children:
        tentacles.remove_child(child)
    
    var stack_step := PI / tentacle_stack_count
    var sector_step := 2 * PI / tentacle_sector_count
    var image: Image = noise_map.get_image()
    # NOTE: To avoid race conditions for when _ready runs before the noise map
    # is initialized.
    if image == null:
        await noise_map.changed
        image = noise_map.get_image()

    var size = image.get_size()

    var multi_mesh := MultiMesh.new()
    multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
    multi_mesh.mesh = tentacle_mesh
    # 1 + 1 for poles
    # (tentacle_stack_count - 1) * (tentacle_sector_count + 1) for regulars
    multi_mesh.instance_count = 1 + 1 + (tentacle_stack_count - 1) * (tentacle_sector_count + 1)

    var instance: int = 0
    for stack in range(tentacle_stack_count + 1):
        var stack_angle = PI / 2 - float(stack) * stack_step
        var xz := radius * cos(stack_angle)
        var y := radius * sin(stack_angle)
        for sector in range(tentacle_sector_count + 1):
            var sector_angle = float(sector) * sector_step
            var x := xz * cos(sector_angle)
            var z := xz * sin(sector_angle)
            var direction := Vector3(x, y, z)
            var bw_value := image.get_pixelv(
                Vector2i(
                    Vector2(
                        float(stack) / float(tentacle_stack_count + 1),
                        float(sector) / float(tentacle_sector_count + 1)
                    ) * Vector2(size)
                )
            ).r
            var height = lerp(
                tentacle_height.x,
                tentacle_height.y,
                bw_value
            )
            var rotation_transform := make_basis(direction)
            var instance_basis := rotation_transform.scaled_local(Vector3(1, height, 1))
            multi_mesh.set_instance_transform(
                instance,
                Transform3D(instance_basis, direction)
            )
            instance += 1
            
            # NOTE: if pole (xz = 0), just draw one and continue
            if stack == 0 or stack == tentacle_stack_count:
                break
    
    $Geometry/Tentacles.multimesh = multi_mesh

func fade_out() -> void:
    material.albedo_color.a = 0.3
    tentacle_material.albedo_color.a = 0.3

# NOTE: we map y-axis to (x, y, z) because the tentacle
# points up, right? It should now point to (x, y, z).
# That's what this function does, but it also makes sure that
# the basis vectors are perpendicular (otherwise, chaos erupts :D)
func make_basis(direction: Vector3) -> Basis:
    var y = direction.normalized()
    var reference = Vector3.RIGHT if abs(y.dot(Vector3.RIGHT)) < 0.99 \
        else Vector3.FORWARD
    var x = reference.cross(y).normalized()
    var z = x.cross(y).normalized()
    return Basis(x, y, z)
