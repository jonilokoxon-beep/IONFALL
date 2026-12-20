class_name ToxicZoneView
extends Node3D
## Draws TOXIC COLLAPSE from a zone snapshot (Snapshot.zone): a tall energy
## wall on the current safe circle, with a thin ring on the next circle while a
## shrink is pending. Drawing only; the server decides everything.
## Toxic green and violet are this game's own danger colours, with moving
## hazard stripes so the edge also reads without colour.

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform vec4 tint : source_color = vec4(0.1, 0.95, 0.3, 1.0);
uniform float strength = 0.45;
void fragment() {
	float h = clamp(UV.y, 0.0, 1.0);
	float stripes = smoothstep(0.35, 0.65, sin((UV.x * 180.0) + (UV.y * 14.0) - TIME * 2.2) * 0.5 + 0.5);
	float fade = pow(1.0 - h, 1.6);
	ALBEDO = mix(tint.rgb * 0.55, vec3(0.62, 0.12, 1.0), stripes * 0.6);
	ALPHA = clamp((0.22 + 0.9 * stripes) * fade * strength * 1.5 + 0.10 * fade, 0.0, 0.85);
}
"""
const HEIGHT := 60.0

var _wall := MeshInstance3D.new()
var _next := MeshInstance3D.new()
var _wall_mesh := CylinderMesh.new()
var _next_mesh := CylinderMesh.new()


func _init() -> void:
	name = "ToxicZoneView"
	_setup(_wall, _wall_mesh, Color(0.1, 0.95, 0.3), 0.6, HEIGHT)
	_setup(_next, _next_mesh, Color(1.0, 1.0, 1.0), 0.25, 8.0)
	visible = false


func _setup(node: MeshInstance3D, mesh: CylinderMesh, color: Color, strength: float, height: float) -> void:
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = height
	mesh.radial_segments = 96
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("strength", strength)
	mesh.material = m
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## `zone`: Snapshot.zone ({} hides it). `ground_y`: where the wall stands.
func show_zone(zone: Dictionary, ground_y: float = 0.0) -> void:
	if zone.is_empty() or int(zone.get("phase", 0)) == BattleRoyaleDirector.Phase.WAITING:
		visible = false
		return
	visible = true
	var r := maxf(float(zone.r), 0.5)
	_wall_mesh.top_radius = r
	_wall_mesh.bottom_radius = r
	_wall.position = Vector3(zone.cx, ground_y + HEIGHT * 0.5, zone.cz)
	var pending := float(zone.tr) < r - 0.5
	_next.visible = pending
	if pending:
		var tr_ := maxf(float(zone.tr), 0.5)
		_next_mesh.top_radius = tr_
		_next_mesh.bottom_radius = tr_
		_next.position = Vector3(zone.tcx, ground_y + 4.0, zone.tcz)
