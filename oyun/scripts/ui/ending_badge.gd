class_name EndingBadge
extends Control
## Bir sonun rozeti: el çizimi madalya. Kazanılınca renkli ve amblemli, kazanılmamışsa kesik çizgili "?".
## Ana menüde (sağ üst) ve bitiş kartında kullanılır. Boyut = custom_minimum_size.
##   wings    altın madalya, iki tüy kanat     (iyi son)
##   betrayal mercan madalya, kırık anahtar    (orta son)
##   fall     mor madalya, düşen yıldız        (kötü son)

const COLORS := {
	"wings": Color(0.98, 0.8, 0.38),
	"betrayal": Color(0.91, 0.46, 0.38),
	"fall": Color(0.62, 0.5, 0.86),
}
const RIBBONS := {
	"wings": Color(0.95, 0.62, 0.3),
	"betrayal": Color(0.62, 0.3, 0.34),
	"fall": Color(0.38, 0.32, 0.6),
}

@export var ending := "wings":
	set(v):
		ending = v
		queue_redraw()
@export var earned := true:
	set(v):
		earned = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(64, 72)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	var s := minf(size.x, size.y * 0.9)
	if s <= 0.0:
		return
	var c := Vector2(size.x / 2.0, s * 0.5)
	var r := s * 0.42
	var sd := hash(ending)
	var ink_w := maxf(2.2, s * 0.05)
	if not earned:
		_draw_locked(c, r, ink_w, sd)
		return
	var col: Color = COLORS.get(ending, Doodle.SUN)
	var rib: Color = RIBBONS.get(ending, Doodle.CORAL)
	# Kurdele uçları (madalyonun altından sarkar): hafif dışa açık, çatallı
	for side: float in [-1.0, 1.0]:
		var top := c + Vector2(side * r * 0.4, r * 0.6)
		var a := r * 0.2
		var h := r * 0.95
		var tail := PackedVector2Array()
		for pt: Vector2 in [Vector2(-a, 0), Vector2(a, 0), Vector2(a, h), Vector2(0, h * 0.78), Vector2(-a, h)]:
			tail.append(top + pt.rotated(side * 0.28))
		Doodle.fill(self, tail, rib)
		Doodle.stroke(self, Doodle.stroke_loop(tail, 1), Doodle.INK, ink_w * 0.8, false)
	# Gölge, dolgu ve dış çizgi
	var disc := Doodle.circle_poly(c, Vector2.ONE * r, 1.2, sd, 28)
	var sh := disc.duplicate()
	for i in sh.size():
		sh[i] += Vector2(3, 4)
	Doodle.fill(self, sh, Color(Doodle.INK, 0.3))
	Doodle.fill(self, disc, col)
	Doodle.stroke(self, Doodle.circle_points(c, Vector2.ONE * r, 1.2, sd, 28), Doodle.INK, ink_w)
	Doodle.stroke(self, Doodle.circle_points(c, Vector2.ONE * r * 0.8, 0.9, sd + 3, 24), Color(Doodle.PAPER, 0.75), ink_w * 0.5)
	match ending:
		"wings":
			_emblem_wings(c, r, ink_w)
		"betrayal":
			_emblem_key(c, r, ink_w)
		"fall":
			_emblem_fall(c, r, ink_w)


func _draw_locked(c: Vector2, r: float, w: float, sd: int) -> void:
	var ring := Doodle.circle_points(c, Vector2.ONE * r, 1.0, sd, 28)
	Doodle.fill(self, Doodle.circle_poly(c, Vector2.ONE * r, 1.0, sd, 28), Color(Doodle.PAPER_DARK, 0.55))
	var i := 0
	while i + 2 < ring.size():
		Doodle.stroke(self, ring.slice(i, i + 3), Color(Doodle.INK, 0.5), w * 0.85, false)
		i += 4
	var f := get_theme_default_font()
	var fs := int(r * 1.15)
	var ts := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(f, Vector2(c.x - ts.x / 2.0, c.y + fs * 0.34), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Doodle.INK, 0.5))


## Kanat çifti: ortadan iki yana yelpaze gibi açılan üçer tüy (0 derece = dik, + sağa yatar)
func _emblem_wings(c: Vector2, r: float, w: float) -> void:
	var base := c + Vector2(0, r * 0.32)
	var size := r * 0.4
	for side: float in [-1.0, 1.0]:
		for a: float in [1.45, 1.0, 0.55]:   # en dıştaki önce, içtekiler üstüne biner
			var rot := side * a
			var dir := Vector2(sin(rot), -cos(rot))
			Doodle.draw_feather(self, base + dir * size * 1.05 + Vector2(side * r * 0.05, 0), size, rot,
					Doodle.PAPER, Doodle.INK, w * 0.6, Doodle.SUN)
	var star := Doodle.star_points(c + Vector2(0, -r * 0.62), r * 0.16, r * 0.055, 4, 0.0, 0.0, 3)
	Doodle.fill(self, star, Doodle.PAPER)
	Doodle.stroke(self, star + PackedVector2Array([star[0]]), Doodle.INK, w * 0.5, false)


## Ortadan kırılmış anahtar: baş (halka), iki parça mil ve dişler
func _emblem_key(c: Vector2, r: float, w: float) -> void:
	var head := c + Vector2(-r * 0.42, -r * 0.3)
	Doodle.fill(self, Doodle.circle_poly(head, Vector2.ONE * r * 0.26, 0.4, 5, 16), Doodle.PAPER)
	Doodle.stroke(self, Doodle.circle_points(head, Vector2.ONE * r * 0.26, 0.4, 5, 16), Doodle.INK, w * 0.85)
	Doodle.stroke(self, Doodle.circle_points(head, Vector2.ONE * r * 0.1, 0.0, 6, 10), Doodle.INK, w * 0.6)
	var dir := Vector2(1.0, 0.85).normalized()
	var perp := dir.orthogonal()
	var a := head + dir * r * 0.26
	var b1 := head + dir * r * 0.66                 # ilk parça burada biter (kırık ağız)
	var b2 := head + dir * r * 0.86                 # ikinci parça buradan başlar
	var end := head + dir * r * 1.32
	Doodle.stroke(self, PackedVector2Array([a, b1 - perp * r * 0.05, b1 + perp * r * 0.05]), Doodle.INK, w * 1.1)
	# kırık ağız: zikzak çizgiler
	Doodle.stroke(self, PackedVector2Array([b1 + perp * r * 0.1, b1 + dir * r * 0.06 - perp * r * 0.04, b1 + dir * r * 0.0 - perp * r * 0.13]), Doodle.INK, w * 0.7)
	Doodle.stroke(self, PackedVector2Array([b2 - perp * r * 0.1, b2 - dir * r * 0.05 + perp * r * 0.05, b2 - dir * r * 0.1 + perp * r * 0.14]), Doodle.INK, w * 0.7)
	Doodle.stroke(self, PackedVector2Array([b2, end]), Doodle.INK, w * 1.1)
	for k: float in [0.0, 0.16]:   # dişler
		var t := end - dir * (r * 0.1 + r * k)
		Doodle.stroke(self, PackedVector2Array([t, t + perp * r * 0.16]), Doodle.INK, w * 0.9)


## Düşen yıldız: parlak yıldız ve arkasında dalgalı kuyruk
func _emblem_fall(c: Vector2, r: float, w: float) -> void:
	var head := c + Vector2(r * 0.3, r * 0.3)
	var tail_end := c + Vector2(-r * 0.62, -r * 0.5)
	Doodle.stroke(self, Doodle.squiggle(head, tail_end, r * 0.07, r * 0.32), Color(Doodle.PAPER, 0.9), w * 0.9)
	var star := Doodle.star_points(head, r * 0.36, r * 0.15, 5, 0.3, 0.0, 7)
	Doodle.fill(self, star, Doodle.PAPER)
	Doodle.stroke(self, star + PackedVector2Array([star[0]]), Doodle.INK, w * 0.8, false)
	for p: Vector2 in [Vector2(-0.1, 0.55), Vector2(0.58, -0.28), Vector2(-0.5, 0.2)]:
		Doodle.fill(self, Doodle.circle_poly(c + p * r, Vector2.ONE * r * 0.05, 0.0, 9, 8), Color(Doodle.PAPER, 0.9))
