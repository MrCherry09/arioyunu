class_name MoveDiagram
extends Control
## Bir hareketi çizgiyle gösteren küçük animasyon: yolcu, el çizimi bir yol boyunca hareketi yapar;
## tuşa basılan anlarda o tuş belirir. Yetenekler ekranının sağ sayfasında kullanılır.
## Aynı yollar (path_points) harita düğmelerindeki küçük simgeler için de kullanılır.

const LOOP := 3.4            ## Bir tekrar (sn)
const MOVE_PART := 0.72      ## Döngünün hareket eden kısmı; kalanı bekleme

var move := "jump":
	set(v):
		move = v
		_rebuild()
var pad := false:
	set(v):
		pad = v
		_rebuild()
var dim := false:
	set(v):
		dim = v
		queue_redraw()
		if _back:
			_back.queue_redraw()

var _t := 0.0
var _back: PaintLayer                   ## Zemin, sahne ve kesikli yol: yolcu hareket ederken değişmez, ayrı katmanda önbellekte kalır
var _event_was_on := false
var _path := PackedVector2Array()
var _marks: Array = []                ## [{"s": 0..1, "action": "jump"}]
var _tex: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(360, 130)
	clip_contents = true
	_tex = EditorPreview.texture_for("player")
	_back = PaintLayer.new(_draw_back)
	_back.show_behind_parent = true   # yolcunun arkasında
	add_child(_back)
	_rebuild()


func _process(delta: float) -> void:
	_t = fmod(_t + delta, LOOP)
	# Zemin katmanı sadece sahne değişince (vuruş yıldızı, konuşma balonu) ya da yıldız dönerken yenilenir
	var ev := _event_on()
	if ev != _event_was_on or (ev and move == "pound"):
		_back.queue_redraw()
	_event_was_on = ev
	queue_redraw()


## Sahnede zamana bağlı beliren bir şey var mı (vuruş yıldızı / konuşma balonu)
func _event_on() -> bool:
	match move:
		"pound":
			return _progress() > 0.85
		"interact":
			return _progress() > 0.95 or _t / LOOP > MOVE_PART
	return false


# =====================================================================
# Yollar (0..1 birim kare içinde)
# =====================================================================

## Parabolik zıplama yayı: a'dan b'ye, tepe noktası apex_y
static func _arc(a: Vector2, b: Vector2, apex_y: float, n := 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var bump := 4.0 * t * (1.0 - t) * (minf(a.y, b.y) - apex_y)
		pts.append(Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t) - bump))
	return pts


static func _join(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var out := a.duplicate()
	out.append_array(b.slice(1))
	return out


static func _length(pts: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l


## Hareketin yolu ve tuşa basılan yer(ler)i: {"path": noktalar, "marks": [{"s": 0..1, "action": eylem}]}
static func spec(id: String) -> Dictionary:
	var path := PackedVector2Array()
	var marks: Array = []
	match id:
		"move", "walk":
			path = PackedVector2Array([Vector2(0.1, 0.74), Vector2(0.9, 0.74)])
			marks = [{"s": 0.0, "action": "move_right"}]
		"jump":
			path = _arc(Vector2(0.12, 0.74), Vector2(0.88, 0.74), 0.2)
			marks = [{"s": 0.0, "action": "jump"}]
		"double_jump":
			var first := _arc(Vector2(0.1, 0.74), Vector2(0.38, 0.5), 0.3)
			var second := _arc(Vector2(0.38, 0.5), Vector2(0.92, 0.74), 0.06)
			path = _join(first, second)
			marks = [{"s": 0.0, "action": "jump"}, {"s": _length(first) / _length(path), "action": "jump"}]
		"glide":
			for i in 41:
				var t := float(i) / 40.0
				path.append(Vector2(0.14 + 0.78 * t, 0.18 + 0.5 * t + 0.035 * sin(t * TAU * 2.0)))
			marks = [{"s": 0.12, "action": "jump"}]
		"dash":
			path = PackedVector2Array([Vector2(0.1, 0.6), Vector2(0.9, 0.6)])
			marks = [{"s": 0.08, "action": "dash"}]
		"updraft":
			for i in 41:
				var t := float(i) / 40.0
				path.append(Vector2(0.5 + 0.13 * sin(t * TAU * 2.0), 0.86 - 0.76 * t))
			marks = [{"s": 0.05, "action": "jump"}]
		"wall_jump":
			var slide := PackedVector2Array([Vector2(0.27, 0.12), Vector2(0.27, 0.5)])
			var hop := _arc(Vector2(0.27, 0.5), Vector2(0.8, 0.3), 0.08)
			path = _join(slide, hop)
			marks = [{"s": _length(slide) / _length(path), "action": "jump"}]
		"slide":
			path = PackedVector2Array([Vector2(0.1, 0.74), Vector2(0.9, 0.74)])
			marks = [{"s": 0.1, "action": "down"}]
		"pound":
			path = PackedVector2Array([Vector2(0.5, 0.06), Vector2(0.5, 0.72)])
			marks = [{"s": 0.12, "action": "down"}]
		"drop":
			path = PackedVector2Array([Vector2(0.5, 0.38), Vector2(0.5, 0.8)])
			marks = [{"s": 0.0, "action": "down"}, {"s": 0.0, "action": "jump"}]
		"interact":
			path = PackedVector2Array([Vector2(0.14, 0.74), Vector2(0.46, 0.74)])
			marks = [{"s": 1.0, "action": "interact"}]
		_:
			path = PackedVector2Array([Vector2(0.1, 0.74), Vector2(0.9, 0.74)])
	return {"path": path, "marks": marks}


## Küçük simge için normalleştirilmiş yol (harita düğmelerinde)
static func path_points(id: String) -> PackedVector2Array:
	return spec(id)["path"]


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var sp := spec(move)
	_path = sp["path"]
	_marks = sp["marks"]
	if _back:
		_back.queue_redraw()


## Birim kare -> çizim alanı: yolun üstünde yolcu için pay bırakır (yolcu çerçeveden taşmasın)
func _map(p: Vector2) -> Vector2:
	return Vector2(p.x * size.x, size.y * (0.34 + 0.62 * p.y))


func _pos_at(s: float) -> Vector2:
	var total := _length(_path)
	if total <= 0.0:
		return _map(_path[0])
	var want := clampf(s, 0.0, 1.0) * total
	var acc := 0.0
	for i in range(1, _path.size()):
		var seg := _path[i].distance_to(_path[i - 1])
		if acc + seg >= want:
			return _path[i - 1].lerp(_path[i], (want - acc) / maxf(seg, 0.0001)) * size
		acc += seg
	return _path[_path.size() - 1] * size


func _progress() -> float:
	var ph := _t / LOOP
	if ph > MOVE_PART:
		return 1.0
	return smoothstep(0.0, 1.0, ph / MOVE_PART)


# =====================================================================
# Çizim
# =====================================================================

func _draw() -> void:
	if _path.is_empty():
		return
	# Yolcu (zemin ve kesikli yol _back katmanında)
	var prog := _progress()
	_draw_traveler(_pos_at(prog), prog)


## Zemin + sahne + kesikli yol (yolcunun arkasında)
func _draw_back(ci: CanvasItem, s: Vector2) -> void:
	if _path.is_empty():
		return
	var ink := Color(Doodle.INK, 0.5 if dim else 1.0)
	var sd := hash(move)
	_props(ci, s, ink, sd)
	var pts := PackedVector2Array()
	for p in _path:
		pts.append(p * s)
	_dashed(ci, pts, Color(Doodle.CORAL, 0.75 if not dim else 0.35), 3.2)


func _dashed(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float) -> void:
	var dash := 12.0
	var gap := 9.0
	var carry := 0.0
	var on := true
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var seg := a.distance_to(b)
		var d := 0.0
		while d < seg:
			var run := (dash if on else gap) - carry
			var e := minf(d + run, seg)
			if on:
				Doodle.stroke(ci, PackedVector2Array([a.lerp(b, d / seg), a.lerp(b, e / seg)]), color, width)
			carry += e - d
			d = e
			if carry >= (dash if on else gap) - 0.001:
				on = not on
				carry = 0.0


func _draw_traveler(pos: Vector2, prog: float) -> void:
	if _tex == null:
		Doodle.fill(self, Doodle.circle_points(pos + Vector2(0, -16), Vector2.ONE * 12.0, 0.5, 3, 14, 1.0), Doodle.SUN)
		return
	var h := 44.0
	var tsz := _tex.get_size()
	var w := h * tsz.x / tsz.y
	var squash := Vector2.ONE
	if move == "slide" and prog > 0.15 and prog < 0.9:
		squash = Vector2(1.25, 0.6)   # alçak geçişte çömelir
	var r := Rect2(pos + Vector2(-w * squash.x / 2.0, -h * squash.y), Vector2(w * squash.x, h * squash.y))
	# Gölge
	Doodle.fill(self, Doodle.circle_points(pos + Vector2(0, 2), Vector2(w * 0.4, 4.0), 0.0, 1, 12, 1.0), Color(Doodle.INK, 0.18))
	if move == "dash":
		for k in 3:  # hız izleri: arkada soluk gölgeler
			var rr := r
			rr.position.x -= (k + 1) * 26.0 * minf(prog * 6.0, 1.0)
			draw_texture_rect(_tex, rr, false, Color(1, 1, 1, 0.28 - k * 0.08) * (0.5 if dim else 1.0))
	draw_texture_rect(_tex, r, false, Color(1, 1, 1, 0.55 if dim else 1.0))


func _props(ci: CanvasItem, s: Vector2, ink: Color, sd: int) -> void:
	var gy := s.y * 0.8
	var ground := func(x0: float, x1: float, y: float) -> void:
		Doodle.stroke(ci, Doodle.line_points(Vector2(s.x * x0, y), Vector2(s.x * x1, y), 1.3, sd), ink, 3.0)
	match move:
		"walk", "jump", "double_jump", "slide", "interact":
			ground.call(0.04, 0.96, gy)
		"dash":
			ground.call(0.04, 0.96, gy)
			for i in 4:  # hız çizgileri
				var y := s.y * (0.4 + 0.1 * i)
				Doodle.stroke(ci, Doodle.line_points(Vector2(s.x * 0.05, y), Vector2(s.x * 0.22, y), 1.0, sd + i), Color(Doodle.SKY, 0.8), 3.0)
		"glide":
			ground.call(0.04, 0.96, s.y * 0.86)
			# Karşılaştırma: süzülmeden düşüş (dik, soluk)
			Doodle.stroke(ci, PackedVector2Array([Vector2(s.x * 0.1, s.y * 0.18), Vector2(s.x * 0.18, s.y * 0.84)]),
					Color(Doodle.INK, 0.2), 2.5)
			Doodle.stroke(ci, Doodle.line_points(Vector2(s.x * 0.04, s.y * 0.14), Vector2(s.x * 0.2, s.y * 0.14), 1.0, sd), ink, 3.0)
		"updraft":
			ground.call(0.3, 0.7, s.y * 0.9)
			for i in 3:  # yükselen rüzgar okları
				var x := s.x * (0.28 + 0.22 * i)
				Doodle.stroke(ci, Doodle.squiggle(Vector2(x, s.y * 0.8), Vector2(x, s.y * 0.22), 3.0, 30.0), Color(Doodle.SKY, 0.8), 3.0)
				Doodle.stroke(ci, PackedVector2Array([Vector2(x - 7, s.y * 0.3), Vector2(x, s.y * 0.2), Vector2(x + 7, s.y * 0.3)]), Color(Doodle.SKY, 0.8), 3.0)
		"wall_jump":
			Doodle.stroke(ci, Doodle.line_points(Vector2(s.x * 0.2, s.y * 0.04), Vector2(s.x * 0.2, s.y * 0.9), 1.3, sd), ink, 4.0)
			for i in 7:  # taş doku çizgileri
				var y := s.y * (0.1 + 0.12 * i)
				Doodle.stroke(ci, PackedVector2Array([Vector2(s.x * 0.12, y), Vector2(s.x * 0.18, y + 6)]), Color(ink, 0.4), 2.5)
			ground.call(0.04, 0.96, s.y * 0.9)
		"pound":
			ground.call(0.04, 0.96, s.y * 0.8)
			if _progress() > 0.85:  # çarpma yıldızı
				Doodle.fill(ci, Doodle.star_points(Vector2(s.x * 0.5, s.y * 0.78), 26.0, 10.0, 8, _t * 3.0, 1.0, sd), Doodle.SUN_LIGHT)
			# Kırılacak blok
			var blk := Rect2(s.x * 0.62, s.y * 0.68, 46, 34)
			Doodle.stroke(ci, Doodle.stroke_loop(Doodle.box_points(blk, 4.0, 0.6, sd)), ink, 3.0)
			Doodle.stroke(ci, PackedVector2Array([blk.position + Vector2(10, 0), blk.position + Vector2(22, 16), blk.position + Vector2(16, 34)]), Color(ink, 0.6), 2.5)
		"drop":
			Doodle.stroke(ci, Doodle.line_points(Vector2(s.x * 0.25, s.y * 0.5), Vector2(s.x * 0.75, s.y * 0.5), 1.0, sd), ink, 6.0)
			Doodle.stroke(ci, Doodle.line_points(Vector2(s.x * 0.25, s.y * 0.5), Vector2(s.x * 0.75, s.y * 0.5), 1.0, sd + 3), Doodle.SUN, 2.5)
			ground.call(0.04, 0.96, s.y * 0.9)
	if move == "slide":
		# Alçak tavan
		var ceil := Rect2(s.x * 0.4, s.y * 0.3, s.x * 0.26, s.y * 0.3)
		Doodle.fill(ci, Doodle.box_points(ceil, 6.0, 0.7, sd), Color(Doodle.PAPER_DARK, 0.9))
		Doodle.stroke(ci, Doodle.stroke_loop(Doodle.box_points(ceil, 6.0, 0.7, sd)), ink, 3.0)
	if move == "interact":
		# Konuşulacak kişi ve konuşma balonu
		var npc := Vector2(s.x * 0.74, gy)
		Doodle.fill(ci, Doodle.circle_points(npc + Vector2(0, -34), Vector2(14, 16), 0.6, 5, 14, 1.0), Doodle.LILAC)
		Doodle.stroke(ci, Doodle.circle_points(npc + Vector2(0, -34), Vector2(14, 16), 0.6, 5, 14), ink, 3.0)
		Doodle.stroke(ci, PackedVector2Array([npc + Vector2(0, -18), npc + Vector2(0, 0)]), ink, 4.0)
		if _progress() > 0.95 or _t / LOOP > MOVE_PART:
			var bub := Rect2(s.x * 0.5, s.y * 0.1, s.x * 0.34, 44)
			var bp := Doodle.box_points(bub, 14.0, 0.8, sd)
			Doodle.fill(ci, bp, Doodle.PAPER)
			Doodle.stroke(ci, Doodle.stroke_loop(bp), ink, 3.0)
			for i in 3:
				Doodle.fill(ci, Doodle.circle_points(bub.position + Vector2(bub.size.x * (0.3 + 0.2 * i), 22), Vector2.ONE * 3.5, 0.0, i, 8, 1.0), ink)
