class_name ParallaxBackdrop
extends Node2D
## Level arka planı: oyun alanının arkasında, kameradan farklı hızda kayan katmanlı manzara (paralaks).
## Uzak katmanlar yavaş, yakın olanlar hızlı kayar: derinlik hissi verir, oynanışı etkilemez.
## Level sahnesinde kök düğümün `backdrop` özelliğinden seçilir (forest / mountain / clouds); şekiller koddan, tohumdan çizilir.
##
## Düzen: her katman Node2D; yerel (0,0) = oyun başındaki kamera merkezi. Katman konumu her karede
##   ref + (kamera - ref) * (1 - kaydırma)
## kaydırma 1 = dünyaya sabit (zemin gibi), 0 = ekrana sabit. Yatay (sx) ve dikey (sy) ayrı verilir.

var camera: Camera2D
var biome := "forest"
var level_rect := Rect2()      ## Level sınırları (piksel)
var horizon_y := 0.0           ## Dünya y'sinde zemin çizgisi (orman: ağaç/tepe tabanları buraya oturur)

var _ref := Vector2.ZERO
var _ready_ref := false
var _layers: Array = []        ## [{"node", "sx", "sy", "drift"}]
var _keep: Array = []          ## Çizim komutlarının kullandığı dokular: bırakılırsa silinir ve beyaz kare çıkar
var _t := 0.0


func _ready() -> void:
	z_index = -40   # gökyüzü geçişinin (-50) üstünde, süslerin (-20) ve zeminin altında
	process_priority = 50   # kamera güncellendikten sonra


func setup(p_camera: Camera2D, p_biome: String, p_rect: Rect2, p_horizon: float) -> void:
	camera = p_camera
	biome = p_biome
	level_rect = p_rect
	horizon_y = p_horizon


func _physics_process(delta: float) -> void:
	if camera == null or not camera.is_inside_tree():
		return
	var c := camera.get_screen_center_position()
	if not _ready_ref:
		_ready_ref = true
		_ref = c
		_build()
	_t += delta
	for l: Dictionary in _layers:
		var n: Node2D = l["node"]
		n.position = _ref + Vector2((c.x - _ref.x) * (1.0 - l["sx"]) + _t * l["drift"], (c.y - _ref.y) * (1.0 - l["sy"]))


# =====================================================================
# Katmanlar
# =====================================================================

func _layer(sx: float, sy: float, z: int, drawer: Callable, drift := 0.0) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(func() -> void: drawer.call(n))
	add_child(n)
	n.queue_redraw()
	_layers.append({"node": n, "sx": sx, "sy": sy, "drift": drift})
	return n


## Bu katmanın yerel x aralığı: kamera level boyunca giderken ekranın göreceği her yer
func _span(sx: float) -> Vector2:
	var half := 620.0
	var left := (level_rect.position.x + half - _ref.x) * sx - half - 600.0
	var right := (level_rect.end.x - half - _ref.x) * sx + half + 600.0
	return Vector2(minf(left, -half - 600.0), maxf(right, half + 600.0))


func _build() -> void:
	match biome:
		"forest":
			_build_forest()
		"mountain":
			_build_mountain()
		"clouds":
			_build_clouds()


func _build_forest() -> void:
	var gy := horizon_y - _ref.y   # zemin çizgisi, yerel y
	_layer(0.06, 0.9, -5, func(n: Node2D) -> void: _puffs(n, _span(0.06), -250.0, 90.0, Color(1, 1, 1, 0.26), 1, 3), 4.0)
	_layer(0.14, 1.0, -4, func(n: Node2D) -> void: _ridge(n, _span(0.14), gy + 30.0, 210.0, Color("a3c6b8"), 11, 0.0035))
	_layer(0.28, 1.0, -3, func(n: Node2D) -> void: _ridge(n, _span(0.28), gy + 30.0, 150.0, Color("86b4a2"), 12, 0.006))
	_layer(0.42, 1.0, -2, func(n: Node2D) -> void: _pines(n, _span(0.42), gy + 30.0, Color("679c88"), 13, 110.0, 220.0, 120.0, 260.0))
	_layer(0.7, 1.0, -1, func(n: Node2D) -> void: _round_trees(n, _span(0.7), gy + 40.0, Color("4f8374", 0.5), Color("5a5048", 0.3), 14, 210.0, 330.0, 520.0, 900.0))


func _build_mountain() -> void:
	# Tırmanırken dağlar yavaşça aşağı kayar (üstlerine çıkılıyor)
	_layer(0.1, 0.12, -5, func(n: Node2D) -> void: _peaks(n, _span(0.1), 380.0, 520.0, 860.0, Color("a9b7d6"), 21, true), 0.0)
	_layer(0.22, 0.22, -4, func(n: Node2D) -> void: _peaks(n, _span(0.22), 470.0, 360.0, 620.0, Color("8c9cc4"), 22, true), 0.0)
	_layer(0.4, 0.4, -3, func(n: Node2D) -> void: _peaks(n, _span(0.4), 560.0, 260.0, 440.0, Color("7385b2"), 23, false), 0.0)
	_layer(0.12, 0.3, -2, func(n: Node2D) -> void: _puffs(n, _span(0.12), 60.0, 260.0, Color(1, 1, 1, 0.14), 24, 3), 7.0)


func _build_clouds() -> void:
	# Cennetten gelen ışık: sağ üstte büyük, yumuşak bir parıltı
	_layer(0.03, 0.05, -6, func(n: Node2D) -> void: _glow(n, Vector2(560.0, -270.0), 520.0, Color(1.0, 0.9, 0.6, 0.2)), 0.0)
	_layer(0.14, 0.6, -5, func(n: Node2D) -> void: _islands(n, _span(0.14), 40.0, 620.0, Color(0.72, 0.68, 0.88, 0.55), 31), 0.0)
	_layer(0.24, 0.7, -4, func(n: Node2D) -> void: _puffs(n, _span(0.24), 360.0, 420.0, Color(1, 1, 1, 0.3), 32, 5), 5.0)
	_layer(0.45, 0.8, -3, func(n: Node2D) -> void: _puffs(n, _span(0.45), 560.0, 340.0, Color(1, 0.97, 0.96, 0.4), 33, 5), 9.0)
	_layer(0.75, 0.9, -2, func(n: Node2D) -> void: _puffs(n, _span(0.75), 660.0, 280.0, Color(1, 0.95, 0.94, 0.5), 34, 4), 14.0)


# =====================================================================
# Şekil çizicileri (hepsi tohumlu, yerel koordinatta)
# =====================================================================

func _rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


## Tepe silueti: üstü dalgalı, altı base_y + 900'e kadar dolu
func _ridge(n: Node2D, span: Vector2, base_y: float, amp: float, col: Color, seed_val: int, freq: float) -> void:
	var r := _rng(seed_val)
	var ph1 := r.randf() * TAU
	var ph2 := r.randf() * TAU
	var pts := PackedVector2Array()
	var x := span.x
	while x <= span.y:
		var h := amp * (0.55 + 0.3 * sin(x * freq + ph1) + 0.15 * sin(x * freq * 2.7 + ph2))
		pts.append(Vector2(x, base_y - h))
		x += 28.0
	pts.append(Vector2(span.y, base_y + 900.0))
	pts.append(Vector2(span.x, base_y + 900.0))
	n.draw_colored_polygon(pts, col)


func _pines(n: Node2D, span: Vector2, base_y: float, col: Color, seed_val: int, h_min: float, h_max: float, gap_min: float, gap_max: float) -> void:
	var r := _rng(seed_val)
	var x := span.x
	n.draw_rect(Rect2(span.x, base_y - 4.0, span.y - span.x, 900.0), col)
	while x < span.y:
		var h := r.randf_range(h_min, h_max)
		var w := h * 0.36
		var tiers := 4
		for i in tiers:
			var ty := base_y - h * 0.75 * (float(i) / tiers)
			var tw := w * (1.0 - 0.18 * i)
			n.draw_colored_polygon(PackedVector2Array([Vector2(x - tw, ty), Vector2(x + tw, ty), Vector2(x, ty - h * 0.42)]), col)
		x += r.randf_range(gap_min, gap_max)


func _round_trees(n: Node2D, span: Vector2, base_y: float, leaf: Color, trunk: Color, seed_val: int, h_min: float, h_max: float, gap_min: float, gap_max: float) -> void:
	var r := _rng(seed_val)
	var x := span.x
	n.draw_rect(Rect2(span.x, base_y - 4.0, span.y - span.x, 900.0), leaf)
	while x < span.y:
		var h := r.randf_range(h_min, h_max)
		var tw := h * 0.07
		n.draw_rect(Rect2(x - tw / 2.0, base_y - h, tw, h), trunk)
		var cr := h * r.randf_range(0.2, 0.3)
		var top := Vector2(x, base_y - h)
		for k in 4:
			var o := Vector2(r.randf_range(-cr * 0.9, cr * 0.9), r.randf_range(-cr * 0.5, cr * 0.7))
			n.draw_colored_polygon(_circle(top + o, cr * r.randf_range(0.75, 1.05), 20), leaf)
		x += r.randf_range(gap_min, gap_max)


## Karlı dağ zirveleri
func _peaks(n: Node2D, span: Vector2, base_y: float, h_min: float, h_max: float, col: Color, seed_val: int, snow: bool) -> void:
	var r := _rng(seed_val)
	var x := span.x
	n.draw_rect(Rect2(span.x, base_y, span.y - span.x, 1600.0), col)
	while x < span.y:
		var h := r.randf_range(h_min, h_max)
		var w := h * r.randf_range(0.7, 1.0)
		var tip := Vector2(x + w, base_y - h)
		n.draw_colored_polygon(PackedVector2Array([Vector2(x, base_y), tip, Vector2(x + w * 2.0, base_y)]), col)
		if snow:
			var sh := h * 0.28
			var sw := w * 0.28
			n.draw_colored_polygon(PackedVector2Array([tip, Vector2(tip.x - sw, tip.y + sh), Vector2(tip.x - sw * 0.35, tip.y + sh * 0.78),
					Vector2(tip.x + sw * 0.1, tip.y + sh * 1.05), Vector2(tip.x + sw * 0.5, tip.y + sh * 0.8), Vector2(tip.x + sw, tip.y + sh)]),
					Color(0.96, 0.97, 1.0, 0.95))
		x += w * r.randf_range(1.0, 1.5)


## Bulut kümeleri: üst üste binen daireler
func _puffs(n: Node2D, span: Vector2, y_center: float, y_spread: float, col: Color, seed_val: int, count_per_screen: int) -> void:
	var r := _rng(seed_val)
	var count := int((span.y - span.x) / 1100.0 * count_per_screen) + 2
	for i in count:
		var cx := r.randf_range(span.x, span.y)
		var cy := y_center + r.randf_range(-y_spread * 0.5, y_spread * 0.5)
		var w := r.randf_range(160.0, 340.0)
		for k in 5:
			var o := Vector2((k - 2) * w * 0.2 + r.randf_range(-12, 12), -absf(k - 2) * w * 0.04 + r.randf_range(-6, 6))
			n.draw_colored_polygon(_circle(Vector2(cx, cy) + o, w * r.randf_range(0.17, 0.26), 22), col)
		n.draw_rect(Rect2(cx - w * 0.45, cy, w * 0.9, w * 0.08), Color(col, col.a * 0.9))


## Uzakta süzülen adacıklar (ters koni)
func _islands(n: Node2D, span: Vector2, y_center: float, y_spread: float, col: Color, seed_val: int) -> void:
	var r := _rng(seed_val)
	var x := span.x
	while x < span.y:
		var w := r.randf_range(160.0, 320.0)
		var cy := y_center + r.randf_range(-y_spread * 0.5, y_spread * 0.5)
		var top := PackedVector2Array()
		for i in 9:
			var a := PI + PI * i / 8.0
			top.append(Vector2(x + w / 2.0 + cos(a) * w / 2.0, cy + sin(a) * w * 0.12))
		top.append(Vector2(x + w * 0.62, cy + w * 0.32))
		top.append(Vector2(x + w * 0.5, cy + w * 0.5))
		top.append(Vector2(x + w * 0.38, cy + w * 0.28))
		n.draw_colored_polygon(top, col)
		x += w + r.randf_range(260.0, 620.0)


## Yumuşak radyal parıltı (gradyan dokusu: bantlaşma yok)
func _glow(n: Node2D, center: Vector2, radius: float, col: Color) -> void:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - size / 2.0, y + 0.5 - size / 2.0).length() / (size / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, col.a * a * a * (3.0 - 2.0 * a)))
	var tex := ImageTexture.create_from_image(img)
	_keep.append(tex)
	n.draw_texture_rect(tex, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)


func _circle(c: Vector2, r: float, segs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var a := TAU * i / segs
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts
