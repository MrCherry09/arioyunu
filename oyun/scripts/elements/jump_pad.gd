@tool
extends Area2D
## Zıplama yastığı: üstüne gelen karakteri yukarı fırlatır. Orijin sol üst.

@export var size := Vector2(80, 16):
	set(v):
		size = v
		queue_redraw()
@export var strength := 1000.0:
	set(v):
		strength = v
		queue_redraw()

var _top: ColorRect


func _ready() -> void:
	if EditorPreview.setup(self):
		return
	collision_layer = 0
	var base := ColorRect.new()
	base.size = Vector2(size.x, size.y * 0.5)
	base.position = Vector2(0, size.y * 0.5)
	base.color = Color(0.35, 0.3, 0.4)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	_top = ColorRect.new()
	_top.size = Vector2(size.x, size.y * 0.5)
	_top.color = Color(1.0, 0.45, 0.75)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)

	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = size / 2.0
	add_child(col)
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_rect(Rect2(0, size.y * 0.5, size.x, size.y * 0.5), Color(0.35, 0.3, 0.4))
	draw_rect(Rect2(0, 0, size.x, size.y * 0.5), Color(1.0, 0.45, 0.75))
	EditorPreview.text(self, Vector2(0, -6), "pad %d" % int(strength), Color(1.0, 0.6, 0.85))


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		(body as Player).bounce(strength)
		Sfx.play("jump_pad")
		var tw := create_tween()
		tw.tween_property(_top, "position:y", -10.0, 0.06)
		tw.tween_property(_top, "position:y", 0.0, 0.2)
