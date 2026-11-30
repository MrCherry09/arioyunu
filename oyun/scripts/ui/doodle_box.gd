@tool
class_name DoodleBox
extends StyleBox
## Elle çizilmiş kutu: kâğıt dolgu, titrek mürekkep kenarı, kayık "baskı" gölgesi. Tema (assets/ui/theme.tres)
## düğme, panel, kaydırıcı vb. için bunu kullanır; editörde Inspector'dan düzenlenebilir.
## Şekil kutu boyutundan türetilen bir tohumla çizilir: aynı boyutlu kutular aynı görünür, kare kare değişmez.
## (Kaynama hareketi Squiggle gölgelendiricisinden gelir.)

@export var fill := Doodle.PAPER:
	set(v):
		fill = v
		emit_changed()
@export var ink := Doodle.INK:
	set(v):
		ink = v
		emit_changed()
@export var line_width := 3.0:
	set(v):
		line_width = v
		emit_changed()
@export var corner := 12.0:
	set(v):
		corner = v
		emit_changed()
@export var wobble := 1.7:
	set(v):
		wobble = v
		emit_changed()
## Kutunun altına/sağına düşen düz gölge (sıfır: yok)
@export var shadow := Vector2(4, 5):
	set(v):
		shadow = v
		emit_changed()
@export var shadow_color := Color(0.16, 0.13, 0.24, 0.42):
	set(v):
		shadow_color = v
		emit_changed()
## İkinci, soluk bir kalem izi (iki kez çizilmiş gibi)
@export var sketch := true:
	set(v):
		sketch = v
		emit_changed()
## Verilen dikdörtgenden dışarı taşar (odak halkası için)
@export var grow := 0.0:
	set(v):
		grow = v
		emit_changed()
@export var seed_offset := 0:
	set(v):
		seed_offset = v
		emit_changed()


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var r := rect.grow(grow - line_width)
	var sd := int(rect.size.x) * 73856093 ^ int(rect.size.y) * 19349663 ^ seed_offset
	var pts := Doodle.box_points(r, corner, wobble, sd)
	if shadow != Vector2.ZERO:
		var sp := pts.duplicate()
		for i in sp.size():
			sp[i] += shadow
		Doodle.rid_fill(to_canvas_item, sp, shadow_color)
	Doodle.rid_fill(to_canvas_item, pts, fill)
	if sketch:
		var p2 := Doodle.box_points(r.grow(2.2), corner + 1.0, wobble * 1.2, sd + 7)
		Doodle.rid_stroke(to_canvas_item, Doodle.stroke_loop(p2, 2), Color(ink, 0.28), maxf(line_width * 0.5, 1.2))
	Doodle.rid_stroke(to_canvas_item, Doodle.stroke_loop(pts), ink, line_width)
