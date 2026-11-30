class_name ParallaxBackdrop
extends Node2D
## Level arka planı: oyun alanının arkasında, kameradan farklı hızda kayan katmanlı manzara (paralaks).
## Uzak katmanlar yavaş, yakın olanlar hızlı kayar: derinlik hissi verir, oynanışı etkilemez.
## Level sahnesinde kök düğümün `backdrop` özelliğinden seçilir (forest / mountain / clouds).
## forest ve mountain: hazır piksel sanat katmanları (assets/backgrounds, CREDITS.md), 2x büyütülüp döşenir;
## clouds: şekiller koddan, tohumdan çizilir.
##
## Düzen: her katman Node2D; yerel (0,0) = oyun başındaki kamera merkezi. Katman konumu her karede
##   ref + (kamera - ref) * (1 - kaydırma)
## kaydırma 1 = dünyaya sabit (zemin gibi), 0 = ekrana sabit. Yatay (sx) ve dikey (sy) ayrı verilir.

const ART_SCALE := 2.0     ## 576x324 resimler 2x: tam ekran (görüntü alanı 1152x648)
const FOREST := "res://assets/backgrounds/forest/"
const MOUNTAIN := "res://assets/backgrounds/mountain/"
const FADE_SHADER := preload("res://assets/shaders/art_fade_top.gdshader")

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
		var drift: float = _t * l["drift"]
		if l.has("period"):
			drift = fposmod(drift, l["period"])  # döşeli katmanda kayma bir kare genişliğinde sarılır: hiç bitmez
		n.position = _ref + Vector2((c.x - _ref.x) * (1.0 - l["sx"]) + drift, (c.y - _ref.y) * (1.0 - l["sy"]))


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


## Resim katmanı: resmi ART_SCALE ile büyütür, yatayda döşer (0. kare oyun başındaki kamera merkezine ortalı). top: resmin üst kenarının yerel y'si.
## mirror: dikişsiz olmayan resimlerde tek sayılı kareler aynalanır. fade_top: üst kenarın saydamlaşacağı oran. Kayma (drift) bir kare genişliğinde sarılır.
func _art(path: String, sx: float, sy: float, z: int, top: float, drift := 0.0, mirror := false, fade_top := 0.0) -> Node2D:
	var tex: Texture2D = load(path)
	var w := tex.get_width() * ART_SCALE
	var h := tex.get_height() * ART_SCALE
	var span := _span(sx)
	var first := floori((span.x + w / 2.0) / w)
	var last := ceili((span.y + w / 2.0) / w)
	var n := _layer(sx, sy, z, func(c: Node2D) -> void:
		for i in range(first, last + 1):
			var x := i * w - w / 2.0   # 0. kare kamera merkezine ortalı: oyun başında resmin tamamı görünür
			if mirror and posmod(i, 2) == 1:
				c.draw_texture_rect(tex, Rect2(x + w, top, -w, h), false)
			else:
				c.draw_texture_rect(tex, Rect2(x, top, w, h), false), drift)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_layers[_layers.size() - 1]["period"] = w * (2.0 if mirror else 1.0)
	if fade_top > 0.0:  # üst kenar yumuşakça sönsün (düz kesik görünmesin)
		var m := ShaderMaterial.new()
		m.shader = FADE_SHADER
		m.set_shader_parameter("fade_height", fade_top)
		n.material = m
	return n


## Ekrana sabit gökyüzü resmi (kamera nereye giderse gitsin ekranı kaplar).
## band_rows > 0: yalnızca üstteki bu kadar satır resimden, altı son bandın düz rengiyle dolar.
func _sky_art(path: String, z: int, band_rows := 0) -> Node2D:
	var tex: Texture2D = load(path)
	var w := tex.get_width() * ART_SCALE
	var h := tex.get_height() * ART_SCALE
	var fill := Color.BLACK
	if band_rows > 0:
		fill = tex.get_image().get_pixel(8, band_rows - 1)
	var n := _layer(0.0, 0.0, z, func(c: Node2D) -> void:
		var r := Rect2(-w / 2.0 - 4.0, -h / 2.0 - 4.0, w + 8.0, h + 8.0)
		if band_rows <= 0:
			c.draw_texture_rect(tex, r, false)
		else:
			var bh := band_rows * ART_SCALE
			c.draw_texture_rect_region(tex, Rect2(r.position, Vector2(r.size.x, bh)), Rect2(0, 0, tex.get_width(), band_rows))
			c.draw_rect(Rect2(r.position.x, r.position.y + bh, r.size.x, r.size.y - bh), fill))
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	_sky_art(FOREST + "sky.png", -6)
	_art(FOREST + "clouds.png", 0.05, 0.0, -5, -324.0, 5.0)
	_art(FOREST + "mountains.png", 0.1, 0.6, -4, -300.0, 0.0, false, 0.3)   # tepeler resmin üst kenarına değer: kesik görünmesin, sisle sönsün
	_art(FOREST + "hills.png", 0.3, 1.0, -3, gy - 480.0)


func _build_mountain() -> void:
	# Tırmanırken dağlar yavaşça aşağı kayar (üstlerine çıkılıyor); en tepede gökyüzü açılır
	_sky_art(MOUNTAIN + "sky.png", -7, 156)
	_art(MOUNTAIN + "clouds.png", 0.04, 0.05, -6, -324.0, 8.0)
	_art(MOUNTAIN + "peak.png", 0.08, 0.1, -5, -324.0, 0.0, true, 0.4)
	_art(MOUNTAIN + "slope.png", 0.22, 0.28, -4, -324.0, 0.0, true)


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
