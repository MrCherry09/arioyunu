extends RefCounted
## Küçük bir piksel-art tuvali: oyunun sahne ve kapı resimlerini kodla çizmek için (tools/make_cutscene_art.gd).
## Hiçbir şey yumuşatılmaz (kenar yumuşatma yok); gradyanlar sıralı (Bayer) dither ile geçilir.
## Işık hep sol üstten gelir: açık tonlar sol/üst, koyu tonlar sağ/alt kenarda.

const BAYER4 := [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

var img: Image
var w: int
var h: int


func _init(p_w: int, p_h: int, fill := Color(0, 0, 0, 0)) -> void:
	w = p_w
	h = p_h
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(fill)


static func hex(s: String) -> Color:
	return Color.html(s)


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h


func px(x: int, y: int, c: Color) -> void:
	if not inside(x, y):
		return
	if c.a >= 0.999:
		img.set_pixel(x, y, c)
	elif c.a > 0.0:
		var d := img.get_pixel(x, y)
		var a := c.a + d.a * (1.0 - c.a)
		img.set_pixel(x, y, Color((c.r * c.a + d.r * d.a * (1.0 - c.a)) / a, (c.g * c.a + d.g * d.a * (1.0 - c.a)) / a,
				(c.b * c.a + d.b * d.a * (1.0 - c.a)) / a, a))


func at(x: int, y: int) -> Color:
	return img.get_pixel(x, y) if inside(x, y) else Color(0, 0, 0, 0)


func rect(x: int, y: int, rw: int, rh: int, c: Color) -> void:
	for j in rh:
		for i in rw:
			px(x + i, y + j, c)


func hline(x0: int, x1: int, y: int, c: Color) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		px(x, y, c)


func vline(x: int, y0: int, y1: int, c: Color) -> void:
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		px(x, y, c)


## Bresenham çizgisi
func line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx := absi(x1 - x0)
	var dy := -absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	while true:
		px(x0, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy


func disc(cx: float, cy: float, r: float, c: Color) -> void:
	for y in range(int(floor(cy - r)), int(ceil(cy + r)) + 1):
		for x in range(int(floor(cx - r)), int(ceil(cx + r)) + 1):
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				px(x, y, c)


func ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		for x in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
			var d := Vector2((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
			if d.length() <= 1.0:
				px(x, y, c)


## Çokgen dolgusu (piksel merkezlerine göre)
func poly(pts: PackedVector2Array, c: Color) -> void:
	var miny := 1e9
	var maxy := -1e9
	for p in pts:
		miny = minf(miny, p.y)
		maxy = maxf(maxy, p.y)
	for y in range(int(floor(miny)), int(ceil(maxy)) + 1):
		var yc := y + 0.5
		var xs: Array[float] = []
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if (a.y <= yc and b.y > yc) or (b.y <= yc and a.y > yc):
				xs.append(a.x + (yc - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		var k := 0
		while k + 1 < xs.size():
			for x in range(int(ceil(xs[k] - 0.5)), int(floor(xs[k + 1] - 0.5)) + 1):
				px(x, y, c)
			k += 2


## Dikey gradyan: ramp (üstten alta renkler), Bayer dither ile geçişler. t_bias: gradyanı yukarı/aşağı kaydırır
func grad_v(x0: int, y0: int, gw: int, gh: int, ramp: Array, dither := true, t_bias := 0.0) -> void:
	var n := ramp.size()
	for y in gh:
		for x in gw:
			var t := clampf(float(y) / maxf(gh - 1, 1) + t_bias, 0.0, 1.0) * (n - 1)
			var i := mini(int(t), n - 2)
			var f := t - i
			var thr := (float(BAYER4[(y0 + y) % 4][(x0 + x) % 4]) + 0.5) / 16.0
			var c: Color = ramp[i + 1] if (dither and f > thr) or (not dither and f > 0.5) else ramp[i]
			px(x0 + x, y0 + y, c)


## Rastgele (tohumlu) serpiştirme: yıldız, çiçek, kıvılcım için
func scatter(rng: RandomNumberGenerator, count: int, x0: int, y0: int, sw: int, sh: int, colors: Array) -> void:
	for i in count:
		px(x0 + rng.randi() % sw, y0 + rng.randi() % sh, colors[rng.randi() % colors.size()])


## Başka bir tuvali (alfa karışımıyla) üstüne koy
func stamp(o: RefCounted, x: int, y: int, flip_x := false) -> void:
	var ow: int = o.w
	var oh: int = o.h
	for j in oh:
		for i in ow:
			var c: Color = o.img.get_pixel(ow - 1 - i if flip_x else i, j)
			if c.a > 0.0:
				px(x + i, y + j, c)


## Opak bölgenin dışına 1 piksel koyu kontur
func outline(col: Color) -> void:
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.5:
					img.set_pixel(x, y, col)
					break


## Opak pikselleri verilen bölgenin içinde yeniden renklendir (maske olarak kullanmak için)
func fill_where(mask: RefCounted, c: Color) -> void:
	for y in h:
		for x in w:
			if mask.at(x, y).a > 0.0:
				px(x, y, c)


func save(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	assert(err == OK, "png kaydedilemedi: %s" % path)
	print("  yazıldı ", path.get_file(), " ", w, "x", h)
