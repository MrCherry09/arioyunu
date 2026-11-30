@tool
extends Area2D
## İçindeki karakteri sürekli iten rüzgar bölgesi. Orijin sol üst.
## Yukarı akım (force.y < 0) süzülürken daha güçlü etki eder.

const WIND_SHADER := preload("res://assets/shaders/fx_wind.gdshader")

@export var size := Vector2(200, 400):
	set(v):
		size = v
		queue_redraw()
@export var force := Vector2(0, -800):
	set(v):
		force = v
		queue_redraw()


func _ready() -> void:
	if EditorPreview.setup(self):
		return
	collision_layer = 0
	# Akış yönünde kayan ince çizgiler (fx_wind shader'ı: ekranı okumaz, web'de de ucuz)
	var bg := ColorRect.new()
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = WIND_SHADER
	m.set_shader_parameter("flow", force.normalized() if force.length() > 0.0 else Vector2.UP)
	m.set_shader_parameter("speed", clampf(force.length() / 600.0, 0.5, 2.0))
	m.set_shader_parameter("rect_size", size)
	bg.material = m
	add_child(bg)

	var p := CPUParticles2D.new()
	p.position = size / 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = size / 2.0
	p.amount = int(clampf(size.x * size.y / 7000.0, 6, 40))
	p.lifetime = 0.8
	p.gravity = Vector2.ZERO
	p.direction = force.normalized()
	p.spread = 4.0
	p.initial_velocity_min = force.length() * 0.3
	p.initial_velocity_max = force.length() * 0.4
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = Color(0.85, 0.95, 1.0, 0.6)
	add_child(p)

	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = size / 2.0
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(0.6, 0.85, 1.0)
	EditorPreview.box(self, Rect2(Vector2.ZERO, size), c, "%s  wind %s" % [name, force], 0.12)
	var mid := size / 2.0
	var reach := minf(minf(size.x, size.y) * 0.4, 160.0)
	if force.length() > 0.0:
		EditorPreview.arrow(self, mid - force.normalized() * reach, mid + force.normalized() * reach, c, 4.0)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		(body as Player).add_wind(self)


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		(body as Player).remove_wind(self)
