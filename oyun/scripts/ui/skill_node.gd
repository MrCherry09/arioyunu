class_name SkillNode
extends Control
## Yetenek haritasındaki bir düğüm: büyük (tüy: açık = sarı tüy, kilitli = asma kilit) ya da küçük (herkesin yaptığı
## hareketler: yolun küçük çizimi). Odaklanınca (kol/klavye/fare) etrafına fosforlu bir halka çizilir ve `selected` sinyali gelir.

signal selected(id: String)

var id := ""
var label := ""
var radius := 40.0
var locked := false
var feather := false       ## Tüy yeteneği (büyük, tüy simgeli)
var part := 0              ## Tüyün bulunduğu bölüm (kilitliyken gösterilir)

var _t := 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(p_id: String, p_label: String, p_radius: float, p_locked: bool, p_feather: bool, p_part := 0) -> SkillNode:
	id = p_id
	label = p_label
	radius = p_radius
	locked = p_locked
	feather = p_feather
	part = p_part
	custom_minimum_size = Vector2(radius * 2.0 + 40.0, radius * 2.0 + 54.0)
	size = custom_minimum_size
	name = "Node_" + id
	return self


var _ring: PaintLayer


func _ready() -> void:
	_ring = PaintLayer.new(_draw_ring)   # seçim halkası: her karede ayrı katmanda yenilenir
	_ring.show_behind_parent = true
	add_child(_ring)
	focus_entered.connect(func() -> void:
		selected.emit(id)
		queue_redraw()
		_ring.queue_redraw())
	focus_exited.connect(func() -> void:
		queue_redraw()
		_ring.queue_redraw())
	mouse_entered.connect(grab_focus)


func _process(delta: float) -> void:
	_t += delta
	if has_focus():
		_ring.queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x / 2.0, radius + 14.0)
	var sd := hash(id)
	var fill := Doodle.PAPER_DARK if locked else (Doodle.SUN_LIGHT if feather else Doodle.PAPER)
	var ink := Color(Doodle.INK, 0.55 if locked else 1.0)
	# Gövde: gölge, dolgu, çizgi (kilitliyse kesikli)
	var ring := Doodle.circle_points(c, Vector2.ONE * radius, 1.2, sd, 34)
	var poly := Doodle.circle_poly(c, Vector2.ONE * radius, 1.2, sd, 34)
	var sh := poly.duplicate()
	for i in sh.size():
		sh[i] += Vector2(4, 5)
	Doodle.fill(self, sh, Color(Doodle.INK, 0.35 if not locked else 0.2))
	Doodle.fill(self, poly, fill)
	if locked and feather:
		_dashed(ring, ink, 3.2)
	else:
		Doodle.stroke(self, ring, ink, 3.4)
	# İçerik
	if feather:
		if locked:
			_draw_lock(c, radius * 0.9)
		else:
			Doodle.draw_feather(self, c + Vector2(0, 2), radius * 0.62, 0.65, Doodle.PAPER, Doodle.INK, 3.0, Doodle.SUN)
			# "bulundu" tik çıkartması
			var tc := c + Vector2(radius * 0.72, -radius * 0.72)
			var tr := Doodle.circle_points(tc, Vector2.ONE * 15.0, 0.6, sd + 2, 16)
			Doodle.fill(self, tr, Doodle.MINT)
			Doodle.stroke(self, tr, Doodle.INK, 2.6)
			Doodle.stroke(self, Doodle.tick_points(tc, 17.0), Doodle.INK, 3.0)
	else:
		var pts := MoveDiagram.path_points(id)
		var box := Rect2(c - Vector2.ONE * radius * 0.62, Vector2.ONE * radius * 1.24)
		var path := PackedVector2Array()
		for p in pts:
			path.append(box.position + p * box.size)
		Doodle.stroke(self, path, Color(Doodle.CORAL, 0.95), 3.2)
		Doodle.fill(self, Doodle.circle_points(path[0], Vector2.ONE * 4.5, 0.0, 1, 8, 1.0), Doodle.INK)
		_arrow_head(path)
	# Adı
	var f := get_theme_default_font()
	var fs := 22 if feather else 20
	var col := Doodle.MUTED if locked else Doodle.INK
	var ts := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(f, Vector2((size.x - ts.x) / 2.0, c.y + radius + 30.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if feather and locked and part > 0:
		var t2 := "Part %d" % part
		var s2 := f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		draw_string(f, Vector2((size.x - s2.x) / 2.0, c.y - radius - 6.0), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Doodle.MUTED)


## Fosforlu seçim halkası (gövdenin arkasında, odaktayken nefes alır)
func _draw_ring(ci: CanvasItem, _s: Vector2) -> void:
	if not has_focus():
		return
	var c := Vector2(size.x / 2.0, radius + 14.0)
	var sd := hash(id)
	var pulse := 1.0 + 0.04 * sin(_t * 6.0)
	Doodle.stroke(ci, Doodle.circle_points(c, Vector2.ONE * (radius + 9.0) * pulse, 1.4, sd + 5, 34, 1.1), Doodle.CORAL, 4.2)
	Doodle.stroke(ci, Doodle.circle_points(c, Vector2.ONE * (radius + 14.0) * pulse, 1.8, sd + 9, 34, 1.06), Color(Doodle.CORAL, 0.45), 2.4)


func _arrow_head(path: PackedVector2Array) -> void:
	if path.size() < 2:
		return
	var tip := path[path.size() - 1]
	var d := (tip - path[path.size() - 2]).normalized()
	var side := d.orthogonal()
	Doodle.stroke(self, PackedVector2Array([tip - d * 9 + side * 6, tip, tip - d * 9 - side * 6]), Doodle.CORAL, 3.2)


func _draw_lock(c: Vector2, s: float) -> void:
	var ink := Color(Doodle.INK, 0.6)
	var sh := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		sh.append(c + Vector2(cos(a) * s * 0.26, -s * 0.02 + sin(a) * s * 0.36))
	Doodle.stroke(self, sh, ink, 4.0)
	var body := Rect2(c + Vector2(-s * 0.4, -s * 0.02), Vector2(s * 0.8, s * 0.56))
	var bp := Doodle.box_points(body, 6.0, 0.7, hash(id))
	Doodle.fill(self, bp, Doodle.PAPER)
	Doodle.stroke(self, Doodle.stroke_loop(bp, 2), ink, 3.4)
	Doodle.fill(self, Doodle.circle_points(body.get_center() + Vector2(0, -3), Vector2.ONE * 5.0, 0.0, 1, 10, 1.0), ink)
	Doodle.stroke(self, PackedVector2Array([body.get_center() + Vector2(0, -3), body.get_center() + Vector2(0, 11)]), ink, 3.4)


func _dashed(pts: PackedVector2Array, color: Color, width: float) -> void:
	var i := 0
	while i + 2 < pts.size():
		Doodle.stroke(self, pts.slice(i, i + 3), color, width)
		i += 4
