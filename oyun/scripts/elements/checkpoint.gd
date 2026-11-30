@tool
extends Area2D
## Kontrol noktası (fener direği): değince burası yeni doğma noktası olur, fener yanar ve oyun KAYDEDİLİR
## (bkz. Level._on_checkpoint, GameFlow.save_checkpoint). "Continue" ve "Load Checkpoint" son kaydedilen
## kontrol noktasından devam eder. Level sahnesinde Entities altına konur; editörde görünür ve sürüklenebilir.
## Orijin ayak hizasında. Adı kayıtta kullanılır: yeniden adlandırırsan eski kayıtlar başa döner.

signal activated(cp: Node)

const POLE_H := 66.0

var active := false
var _lamp: Sprite2D
var _glow: Sprite2D
var _t := 0.0


func _ready() -> void:
	if EditorPreview.setup(self):
		return
	add_to_group("checkpoints")
	collision_layer = 0
	var pole := ColorRect.new()
	pole.size = Vector2(6, POLE_H)
	pole.position = Vector2(-3, -POLE_H)
	pole.color = Color(0.36, 0.27, 0.2)
	pole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pole)
	var lk := PixelArt.look("lantern")
	_lamp = PixelArt.sprite(lk[0], lk[1])
	_lamp.position = Vector2(0, -POLE_H + 2.0)
	add_child(_lamp)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.9, 0.55, 0.7), Color(1.0, 0.9, 0.55, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 96
	gt.height = 96
	_glow = Sprite2D.new()
	_glow.texture = gt
	_glow.position = Vector2(0, -POLE_H - 14.0)
	_glow.scale = Vector2(1.6, 1.6)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.hide()
	add_child(_glow)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(48, 90)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -45)
	add_child(col)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if active:
		_t += delta
		_glow.modulate.a = 0.75 + 0.25 * sin(_t * 3.0)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not active:
		get_tree().call_group("checkpoints", "deactivate")
		set_active(true)
		Sfx.play("checkpoint")
		(body as Player).set_spawn(spawn_position())
		activated.emit(self)


## Oyuncunun doğacağı yer
func spawn_position() -> Vector2:
	return global_position + Vector2(0, -25)


## Feneri yak / söndür (kayıttan devam ederken sessizce yakmak için de kullanılır)
func set_active(on: bool) -> void:
	active = on
	if _lamp == null:
		return
	var lk := PixelArt.look("lantern_on" if on else "lantern")
	var s := PixelArt.sprite(lk[0], lk[1])
	_lamp.texture = s.texture
	s.free()
	_lamp.self_modulate = Color(1.3, 1.3, 1.2) if on else Color.WHITE
	_glow.visible = on


func deactivate() -> void:
	set_active(false)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_rect(Rect2(-3, -POLE_H, 6, POLE_H), Color(0.36, 0.27, 0.2))
	EditorPreview.look(self, "lantern_on", Vector2(0, -POLE_H + 2.0))
	EditorPreview.text(self, Vector2(-40, -POLE_H - 40.0), "checkpoint: " + name, Color(1.0, 0.92, 0.6))
