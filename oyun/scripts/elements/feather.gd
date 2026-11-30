@tool
extends Area2D
## Meleğin yetenek tüyü: oyuncu dokununca `ability` açılır (bkz. Abilities, Level.unlock_ability).
## Level sahnesinde Entities altına konur; editörde görünür ve sürüklenebilir. Orijin tüyün ortasında.
## Yetenek zaten açıksa (ör. debug ile ileri bir levelden gelindiyse) level onu gizler.

signal collected(node: Node)

@export_enum("double_jump", "glide", "dash", "updraft") var ability := "double_jump":
	set(v):
		ability = v
		queue_redraw()

var taken := false
var _sprite: Sprite2D
var _glow: Sprite2D
var _t := 0.0


func _ready() -> void:
	if EditorPreview.setup(self):
		return
	add_to_group("feathers")
	collision_layer = 0
	_t = randf() * 3.0

	_glow = Sprite2D.new()
	_glow.texture = _glow_texture()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.modulate = Color(1.0, 0.9, 0.6, 0.55)
	add_child(_glow)

	_sprite = PixelArt.sprite(PixelArt.FEATHER, PixelArt.FEATHER_PAL)
	_sprite.centered = true
	_sprite.offset = Vector2.ZERO
	_sprite.rotation = 0.35
	_sprite.self_modulate = Color(1.3, 1.3, 1.25)
	add_child(_sprite)

	var sparkle := CPUParticles2D.new()
	sparkle.amount = 10
	sparkle.lifetime = 1.4
	sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 26.0
	sparkle.direction = Vector2.UP
	sparkle.spread = 30.0
	sparkle.gravity = Vector2.ZERO
	sparkle.initial_velocity_min = 8.0
	sparkle.initial_velocity_max = 22.0
	sparkle.scale_amount_min = 2.0
	sparkle.scale_amount_max = 3.0
	sparkle.color = Color(1.0, 0.95, 0.7, 0.9)
	add_child(sparkle)

	var shape := CircleShape2D.new()
	shape.radius = 30.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	# Piksel adımlı süzülme ve nabız gibi atan ışık
	_sprite.position.y = roundf(sin(_t * 2.2) * 2.0) * PixelArt.PIXEL
	var k := 0.85 + 0.15 * sin(_t * 3.0)
	_glow.scale = Vector2.ONE * k


func _on_body_entered(body: Node2D) -> void:
	if taken or not visible or not body is Player:
		return
	taken = true
	set_deferred("monitoring", false)
	Sfx.play("unlock")
	collected.emit(self)
	# Alınınca bir ışık sütunu yükselir ve altında altın bir halka açılır (shader'lar: bkz. Fx)
	var world := get_parent()
	if world:
		var base := global_position + Vector2(0, 50)
		Fx.pillar_burst(world, base, Color(1.0, 0.78, 0.32), Color(1.0, 0.97, 0.86))
		Fx.ring(world, base, Color(1.0, 0.9, 0.55), 300.0, 0.8, 0.3, 0.2, 1)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position:y", position.y - 60.0, 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_property(_glow, "scale", Vector2.ONE * 2.5, 0.5)
	tw.chain().tween_callback(queue_free)


## Yumuşak, dairesel ışık (dokuyu bir kez üret)
static var _glow_tex: Texture2D
static func _glow_texture() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 96
		t.height = 96
		_glow_tex = t
	return _glow_tex


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_circle(Vector2.ZERO, 34.0, Color(1.0, 0.9, 0.55, 0.25))
	EditorPreview.look(self, "feather", Vector2(0, 21))
	EditorPreview.text(self, Vector2(-40, -36), "feather: " + Abilities.display_name(ability),
			Color(1.0, 0.92, 0.6))
