@tool
extends Node3D
class_name Tentacle

@onready var material: StandardMaterial3D = $MeshInstance3D.get_active_material(0)

@export var num_vertices: int = 5:
    set(new_num_vertices):
        num_vertices = new_num_vertices
        update_mesh()
@export var height: float = 1.0:
    set(new_height):
        height = new_height
        update_mesh()
@export var radius: float = 1.0:
    set(new_radius):
        radius = new_radius
        update_mesh()

func _ready() -> void:
    update_mesh()

func update_mesh():
    if not has_node("MeshInstance3D"):
        return
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    
    var vertices := PackedVector3Array()
    vertices.append(Vector3(0, height, 0))
    for v in range(num_vertices + 1):
        var theta := float(v) / float(num_vertices) * 2 * PI
        var pos := radius * Vector3(cos(theta), 0, sin(theta))
        vertices.append(pos)
    var mesh := ArrayMesh.new()
    st.add_triangle_fan(vertices)
    st.generate_normals()
    st.commit(mesh)
    $MeshInstance3D.mesh = mesh

func fade_out() -> void:
    material.albedo_color.a = 0.0
