class_name Fx
extends RefCounted
## Paylaşılan görsel efekt yardımcıları: halka (şok dalgası), ışık sütunu patlaması, kamera sarsıntısı
## ve efekt parçacıkları için kodla çizilen küçük piksel-art dokular (bir kez üretilip önbelleğe alınır).
## Hepsi 3x piksel ölçeğinde (PixelArt.PIXEL) çizilir ve ekranı okumaz: web'de de ucuz.

const RING_SHADER := preload("res://assets/shaders/fx_ring.gdshader")
const PILLAR_SHADER := preload("res://assets/shaders/fx_light_pillar.gdshader")
const PIXEL := 3.0

static var _tex := {}


# =====================================================================
# Sahne efektleri
# =====================================================================

## Genişleyen halka. pos: dünya konumu, diameter: en büyük çap (piksel), squash: dikey basıklık (yerde ~0.3)
static func ring(parent: Node, pos: Vector2, color: Color, diameter: float, duration: float,
		squash := 1.0, thickness := 0.16, z := 1, intensity := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = white()
	s.scale = Vector2.ONE * diameter / 2.0
	s.z_index = z
	var m := ShaderMaterial.new()
	m.shader = RING_SHADER
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("squash", squash)
	m.set_shader_parameter("thickness", thickness)
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("pixels", maxf(diameter / PIXEL, 8.0))   # hücre = 1 oyun pikseli
	m.set_shader_parameter("progress", 0.0)
	s.material = m
	parent.add_child(s)
	s.global_position = pos
	var tw := s.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, duration)
	tw.tween_callback(s.queue_free)
	return s


## Tek atımlık ışık sütunu (tüy alınca vb.). pos: sütunun zemin noktası (dünya)
static func pillar_burst(parent: Node, pos: Vector2, main: Color, core: Color, size := Vector2(240, 480),
		duration := 1.9) -> ColorRect:
	var ground := 0.9
	var r := ColorRect.new()
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.z_index = 3
	var m := ShaderMaterial.new()
	m.shader = PILLAR_SHADER
	m.set_shader_parameter("color_main", main)
	m.set_shader_parameter("color_core", core)
	m.set_shader_parameter("ground_y", ground)
	m.set_shader_parameter("rect_aspect", size.y / size.x)
	m.set_shader_parameter("progress", 0.0)
	r.material = m
	parent.add_child(r)
	r.global_position = pos - Vector2(size.x / 2.0, size.y * ground)
	var tw := r.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, duration)
	tw.tween_callback(r.queue_free)
	return r


## Kısa, piksel ızgarasına oturan kamera sarsıntısı ("Screen Shake" ayarı kapalıysa hiçbir şey yapmaz)
static func shake(node: Node, amount: float) -> void:
	var settings := node.get_node_or_null("/root/SettingsManager")
	if settings and not settings.get_setting("screenshake"):
		return
	var cam := node.get_viewport().get_camera_2d()
	if cam == null:
		return
	var tw := cam.create_tween()
	for i in 5:
		var amp := amount * (5 - i) / 5.0
		tw.tween_property(cam, "offset", Vector2(roundf(randf_range(-amp, amp) / PIXEL) * PIXEL,
				roundf(randf_range(-amp, amp) / PIXEL) * PIXEL), 0.03)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.03)


# =====================================================================
# Dokular (kodla çizilir, önbelleğe alınır)
# =====================================================================

static func _cached(key: String, maker: Callable) -> Texture2D:
	if not _tex.has(key):
		_tex[key] = maker.call()
	return _tex[key]


static func _img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	return img


static func _tex_of(img: Image) -> Texture2D:
	return ImageTexture.create_from_image(img)


## 2x2 düz beyaz (halka sprite'ı, enkaz parçası)
static func white() -> Texture2D:
	return _cached("white", func() -> Texture2D:
		var img := _img(2, 2)
		img.fill(Color.WHITE)
		return _tex_of(img))


## Yuvarlak toz parçası (5x5)
static func puff() -> Texture2D:
	return _cached("puff", func() -> Texture2D:
		var img := _img(5, 5)
		for y in 5:
			for x in 5:
				var d := Vector2(x - 2.0, y - 2.0).length()
				if d <= 1.6:
					img.set_pixel(x, y, Color.WHITE)
				elif d <= 2.2:
					img.set_pixel(x, y, Color(1, 1, 1, 0.55))
		return _tex_of(img))


## Dört kollu parıltı (5x5)
static func spark() -> Texture2D:
	return _cached("spark", func() -> Texture2D:
		var img := _img(5, 5)
		img.set_pixel(2, 2, Color.WHITE)
		for k in [1, 2]:
			var a := 0.9 if k == 1 else 0.5
			for v: Vector2i in [Vector2i(2 + k, 2), Vector2i(2 - k, 2), Vector2i(2, 2 + k), Vector2i(2, 2 - k)]:
				img.set_pixelv(v, Color(1, 1, 1, a))
		return _tex_of(img))


## İnce hız çizgisi (2x10): ucu parlak, kuyruğu solar. particle_flag_align_y ile hıza hizalanır (parlak uç önde)
static func streak() -> Texture2D:
	return _cached("streak", func() -> Texture2D:
		var img := _img(2, 10)
		for y in 10:
			var a := clampf(float(y) / 9.0, 0.0, 1.0)
			a = snappedf(a, 0.25)
			for x in 2:
				img.set_pixel(x, y, Color(1, 1, 1, a))
		return _tex_of(img))


## Küçük tüy (7x13): beyaz damar, açık gövde, altın kenar
static func feather() -> Texture2D:
	return _cached("feather", func() -> Texture2D:
		var img := _img(7, 13)
		for y in 13:
			var t := y / 12.0
			var half := 3.0 * pow(sin(t * PI), 0.75)
			for x in 7:
				var dx := absf(x - 3.0)
				if dx <= half + 0.01:
					var c := Color(0.99, 0.93, 0.74)
					if dx < 0.6:
						c = Color(1.0, 1.0, 0.96)
					elif dx > half - 0.9:
						c = Color(1.0, 0.84, 0.46)
					img.set_pixel(x, y, c)
		return _tex_of(img))


## Süzülürken sırtta açılan kanat: kavisli üst kenar, arka kenarda 5 sivri tüy ucu. Orijin (omuz kökü): WING_ROOT
const WING_ROOT := Vector2(2, 19)

static func wing() -> Texture2D:
	return _cached("wing", func() -> Texture2D:
		var w := 30
		var h := 24
		var img := _img(w, h)
		# Dış hat: kökten üst kenara, kanat ucuna, sonra arka kenarda sivri tüy uçları ve aralarındaki girintiler
		var outline := PackedVector2Array([
				Vector2(1, 20), Vector2(1, 14), Vector2(4, 8), Vector2(9, 4), Vector2(15, 2), Vector2(22, 2), Vector2(29, 4),
				Vector2(23, 7), Vector2(27, 11), Vector2(20, 12), Vector2(23, 16), Vector2(16, 15), Vector2(18, 20),
				Vector2(12, 17), Vector2(12, 22), Vector2(8, 19), Vector2(4, 22)])
		# Tüyleri ayıran çizgiler: kökten girintilere
		var notches := [Vector2(23, 7), Vector2(20, 12), Vector2(16, 15), Vector2(12, 17), Vector2(8, 19)]
		for y in h:
			for x in w:
				var pt := Vector2(x + 0.5, y + 0.5)
				if not Geometry2D.is_point_in_polygon(pt, outline):
					continue
				var d := clampf(pt.distance_to(WING_ROOT) / 27.0, 0.0, 1.0)
				var col := Color(1.0, 0.99, 0.94).lerp(Color(1.0, 0.82, 0.45), clampf((d - 0.35) * 1.5, 0.0, 1.0))
				img.set_pixel(x, y, col)
		for n: Vector2 in notches:
			var steps := int(n.distance_to(WING_ROOT) * 2.0)
			for i in steps:
				var q := WING_ROOT.lerp(n, float(i) / steps)
				var xi := int(q.x)
				var yi := int(q.y)
				if i > 8 and xi >= 0 and yi >= 0 and xi < w and yi < h and img.get_pixel(xi, yi).a > 0.0:
					img.set_pixel(xi, yi, Color(0.96, 0.74, 0.34))
		# Üst kenarı altınla çiz (kanadın silüeti okunsun)
		for i in range(outline.size() - 1):
			if i > 6:
				break
			var a_pt := outline[i]
			var b_pt := outline[i + 1]
			var steps2 := int(a_pt.distance_to(b_pt) * 2.0)
			for j in steps2 + 1:
				var q2 := a_pt.lerp(b_pt, float(j) / maxi(steps2, 1))
				var x2 := clampi(int(q2.x), 0, w - 1)
				var y2 := clampi(int(q2.y), 0, h - 1)
				if img.get_pixel(x2, y2).a > 0.0:
					img.set_pixel(x2, y2, Color(1.0, 0.78, 0.34))
		return _tex_of(img))


## Yumuşak yuvarlak parıltı (64x64), toplamalı karışımla kullanılır
static func glow() -> Texture2D:
	return _cached("glow", func() -> Texture2D:
		var size := 64
		var img := _img(size, size)
		for y in size:
			for x in size:
				var d := Vector2(x + 0.5 - size / 2.0, y + 0.5 - size / 2.0).length() / (size / 2.0)
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
		return _tex_of(img))
