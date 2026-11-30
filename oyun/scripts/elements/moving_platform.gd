@tool
extends AnimatableBody2D
## İki nokta arasında gidip gelen platform. Üstündeki karakteri taşır. Orijin sol üst.

@export var size := Vector2(160, 24):
	set(v):
		size = v
		queue_redraw()
@export var travel := Vector2(300, 0):  ## Başlangıca göre gidilecek uzaklık
	set(v):
		travel = v
		queue_redraw()
@export var duration := 2.0             ## Tek yön süresi
@export var color := Color(0.4, 0.7, 0.55):
	set(v):
		color = v
		queue_redraw()


func _ready() -> void:
	if EditorPreview.setup(self):
		return
	var vis := ColorRect.new()
	vis.size = size
	vis.color = color
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vis)
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = size / 2.0
	add_child(col)

	var start := position
	var tw := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "position", start + travel, duration)
	tw.tween_interval(0.3)
	tw.tween_property(self, "position", start, duration)
	tw.tween_interval(0.3)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	draw_rect(Rect2(Vector2.ZERO, size), color)
	draw_rect(Rect2(travel, size), Color(color, 0.3))
	draw_rect(Rect2(travel, size), Color(color, 0.8), false, 2.0)
	EditorPreview.arrow(self, size / 2.0, travel + size / 2.0, color.lightened(0.3), 2.0)
	EditorPreview.text(self, Vector2(0, -6), name + " (moves)", color.lightened(0.4))
