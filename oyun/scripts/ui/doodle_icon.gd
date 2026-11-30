class_name DoodleIcon
extends Control
## El çizimi küçük ikonlar: tüy, kilit, ışık topu, tik, yıldız, ok. Boyut = custom_minimum_size.
## `progress` (0..1) tik ve çizgi ikonlarında çizimin ne kadarının görüneceğini söyler (kalemle çiziliyormuş gibi).

@export_enum("feather", "lock", "orb", "tick", "star", "arrow", "dot") var kind := "feather":
	set(v):
		kind = v
		queue_redraw()
@export var color := Doodle.SUN_LIGHT:
	set(v):
		color = v
		queue_redraw()
@export var ink := Doodle.INK:
	set(v):
		ink = v
		queue_redraw()
@export_range(0.0, 1.0) var progress := 1.0:
	set(v):
		progress = v
		queue_redraw()
@export var dim := false:    ## Soluk (kilitli) çizim
	set(v):
		dim = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		return
	var c := size / 2.0
	var ink_c := Color(ink, 0.45 if dim else 1.0)
	var w := maxf(2.0, s * 0.06)
	var sd := hash(kind)
	match kind:
		"feather":
			Doodle.draw_feather(self, c, s * 0.46, 0.65, Doodle.PAPER if not dim else Doodle.PAPER_DARK, ink_c,
					maxf(2.0, s * 0.035), color if not dim else Doodle.PAPER_DARK)
		"orb":
			Doodle.fill(self, Doodle.circle_points(c, Vector2.ONE * s * 0.3, 0.6, sd, 20, 1.0), color)
			Doodle.stroke(self, Doodle.circle_points(c, Vector2.ONE * s * 0.3, 0.8, sd, 20), ink_c, w)
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector2(cos(a), sin(a))
				Doodle.stroke(self, PackedVector2Array([c + d * s * 0.38, c + d * s * 0.48]), ink_c, w * 0.8)
			Doodle.stroke(self, Doodle.line_points(c + Vector2(-s * 0.1, -s * 0.06), c + Vector2(-s * 0.02, -s * 0.14), 0.3, sd),
					Doodle.PAPER, w * 0.8)
		"lock":
			var body := Rect2(c + Vector2(-s * 0.28, -s * 0.02), Vector2(s * 0.56, s * 0.42))
			var sh := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				sh.append(c + Vector2(cos(a) * s * 0.17, -s * 0.02 + sin(a) * s * 0.26))
			Doodle.stroke(self, sh, ink_c, w * 1.2)
			var bp := Doodle.box_points(body, s * 0.06, 0.6, sd)
			Doodle.fill(self, bp, color if not dim else Doodle.PAPER_DARK)
			Doodle.stroke(self, Doodle.stroke_loop(bp, 2), ink_c, w)
			Doodle.fill(self, Doodle.circle_points(body.get_center() + Vector2(0, -s * 0.02), Vector2.ONE * s * 0.045, 0.0, 1, 10, 1.0), ink_c)
			Doodle.stroke(self, PackedVector2Array([body.get_center(), body.get_center() + Vector2(0, s * 0.1)]), ink_c, w * 0.9)
		"tick":
			var pts := Doodle.tick_points(c, s * 0.9)
			var n := maxi(2, int(ceil(pts.size() * progress)))
			if progress > 0.0:
				var part := pts.slice(0, n)
				if n < pts.size() and n >= 2:  # son parçayı oranla kısalt
					var f := fmod(pts.size() * progress, 1.0)
					part[n - 1] = pts[n - 2].lerp(pts[n - 1], f if f > 0.0 else 1.0)
				Doodle.stroke(self, part, Color(color, 1.0), w * 1.7)
		"star":
			var pts2 := Doodle.star_points(c, s * 0.46, s * 0.2, 5, 0.0, 0.5, sd)
			Doodle.fill(self, pts2, color)
			pts2.append(pts2[0])
			Doodle.stroke(self, pts2, ink_c, w)
		"arrow":
			Doodle.stroke(self, PackedVector2Array([c + Vector2(-s * 0.4, 0), c + Vector2(s * 0.4, 0)]), ink_c, w * 1.2)
			Doodle.stroke(self, PackedVector2Array([c + Vector2(s * 0.12, -s * 0.28), c + Vector2(s * 0.42, 0), c + Vector2(s * 0.12, s * 0.28)]), ink_c, w * 1.2)
		"dot":
			Doodle.fill(self, Doodle.circle_points(c, Vector2.ONE * s * 0.3, 0.5, sd, 14, 1.0), color)
