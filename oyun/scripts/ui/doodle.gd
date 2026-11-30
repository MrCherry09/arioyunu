@tool
class_name Doodle
extends RefCounted
## El çizimi şekil yardımcıları: titrek dikdörtgen, daire, yıldız, tüy, tik, çizgi...
## Şekiller hep aynı tohumdan aynı çıkar (her karede değişmez); "kaynama" hareketi Squiggle gölgelendiricisinden gelir.
## Noktaları üretir (box_points, circle_points...), çizmek için stroke()/fill() (CanvasItem) ya da
## rid_stroke()/rid_fill() (StyleBox._draw içinde) kullanılır.

# --- Renkler (kâğıt ve mürekkep) ---
const INK := Color("2a2438")
const PAPER := Color("f6efdc")
const PAPER_DARK := Color("e6dbbd")
const SUN := Color("f2b544")
const SUN_LIGHT := Color("ffe08a")
const CORAL := Color("e8705a")
const MINT := Color("78c9a4")
const SKY := Color("7db4e6")
const LILAC := Color("b29be0")
const MUTED := Color("7a7290")        ## Kâğıt üstünde soluk mürekkep
const NIGHT_TOP := Color("14102e")
const NIGHT_BOTTOM := Color("3b2f73")


# =====================================================================
# Geometri
# =====================================================================

## Pürüzsüz rastgele titreşim: n değer, genlik amp (her ucu ±amp civarı)
static func jitter(n: int, rng: RandomNumberGenerator, amp: float) -> PackedFloat32Array:
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in n:
		raw[i] = rng.randf_range(-1.0, 1.0)
	for _pass in 2:
		var s := raw.duplicate()
		for i in n:
			s[i] = (raw[(i - 1 + n) % n] + raw[i] * 2.0 + raw[(i + 1) % n]) * 0.25
		raw = s
	for i in n:
		raw[i] *= amp * 2.2
	return raw


static func _rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


## Yuvarlak köşeli, elle çizilmiş dikdörtgen (kapalı halka; son nokta ilkine bağlanır)
static func box_points(rect: Rect2, radius: float, wobble: float, seed_val: int, step := 20.0) -> PackedVector2Array:
	var rng := _rng(seed_val)
	radius = minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pos := rect.position
	var end := rect.end
	var pts := PackedVector2Array()
	var nrm := PackedVector2Array()
	var edge := func(a: Vector2, b: Vector2, n: Vector2) -> void:
		var count := maxi(1, int(a.distance_to(b) / step))
		for i in count:
			pts.append(a.lerp(b, float(i) / count))
			nrm.append(n)
	var arc := func(c: Vector2, a0: float, a1: float) -> void:
		var segs := 5 if radius > 3.0 else 1
		for i in segs:
			var a := lerpf(a0, a1, float(i) / segs)
			var d := Vector2(cos(a), sin(a))
			pts.append(c + d * radius)
			nrm.append(d)
	edge.call(Vector2(pos.x + radius, pos.y), Vector2(end.x - radius, pos.y), Vector2.UP)
	arc.call(Vector2(end.x - radius, pos.y + radius), -PI / 2.0, 0.0)
	edge.call(Vector2(end.x, pos.y + radius), Vector2(end.x, end.y - radius), Vector2.RIGHT)
	arc.call(Vector2(end.x - radius, end.y - radius), 0.0, PI / 2.0)
	edge.call(Vector2(end.x - radius, end.y), Vector2(pos.x + radius, end.y), Vector2.DOWN)
	arc.call(Vector2(pos.x + radius, end.y - radius), PI / 2.0, PI)
	edge.call(Vector2(pos.x, end.y - radius), Vector2(pos.x, pos.y + radius), Vector2.LEFT)
	arc.call(Vector2(pos.x + radius, pos.y + radius), PI, PI * 1.5)
	var j := jitter(pts.size(), rng, wobble)
	for i in pts.size():
		pts[i] += nrm[i] * j[i]
	return pts


## Kapalı halkayı kalemin tam kapatamadığı gibi çiz: son birkaç nokta ilkinin biraz yanından geçer
static func stroke_loop(pts: PackedVector2Array, overlap := 3, nudge := Vector2(1.6, -1.2)) -> PackedVector2Array:
	var out := pts.duplicate()
	for i in mini(overlap, pts.size()):
		out.append(pts[i] + nudge * (1.0 + 0.4 * i))
	return out


## Elle çizilmiş daire/elips (1.1 tur: başlangıcı geçer)
static func circle_points(center: Vector2, radius: Vector2, wobble: float, seed_val: int, segs := 30, turns := 1.08) -> PackedVector2Array:
	var rng := _rng(seed_val)
	var a0 := rng.randf() * TAU
	var j := jitter(segs, rng, wobble)
	var out := PackedVector2Array()
	var total := int(segs * turns)
	for i in total + 1:
		var a := a0 + TAU * float(i) / segs
		var k := j[i % segs]
		out.append(center + Vector2(cos(a) * (radius.x + k), sin(a) * (radius.y + k)))
	return out


## Elle çizilmiş çizgi (dik yönde titrek), açık uçlu
static func line_points(a: Vector2, b: Vector2, wobble: float, seed_val: int, step := 14.0) -> PackedVector2Array:
	var rng := _rng(seed_val)
	var count := maxi(2, int(a.distance_to(b) / step))
	var n := (b - a).orthogonal().normalized()
	var j := jitter(count + 1, rng, wobble)
	var out := PackedVector2Array()
	for i in count + 1:
		out.append(a.lerp(b, float(i) / count) + n * j[i])
	return out


## Dalgalı çizgi (altı çizili vurgu gibi)
static func squiggle(a: Vector2, b: Vector2, amp := 3.0, period := 22.0) -> PackedVector2Array:
	var count := maxi(2, int(a.distance_to(b) / 4.0))
	var n := (b - a).orthogonal().normalized()
	var out := PackedVector2Array()
	for i in count + 1:
		var t := float(i) / count
		out.append(a.lerp(b, t) + n * sin(t * a.distance_to(b) / period * TAU) * amp)
	return out


## Yıldız (n köşe). inner/outer oranı ile sivrilik ayarlanır; n=4 ve küçük oran = parıltı
static func star_points(center: Vector2, r_out: float, r_in: float, n: int, rot: float, wobble := 0.0, seed_val := 1) -> PackedVector2Array:
	var rng := _rng(seed_val)
	var j := jitter(n * 2, rng, wobble)
	var out := PackedVector2Array()
	for i in n * 2:
		var a := rot + PI * float(i) / n - PI / 2.0
		var r := (r_out if i % 2 == 0 else r_in) + j[i]
		out.append(center + Vector2(cos(a), sin(a)) * r)
	return out


## Tik işareti (✓): üç kontrol noktası, hafif eğri
static func tick_points(center: Vector2, size: float) -> PackedVector2Array:
	var keys := [Vector2(-0.46, 0.02), Vector2(-0.14, 0.38), Vector2(0.52, -0.46)]
	var out := PackedVector2Array()
	for seg in 2:
		for i in 6:
			var t := float(i) / 6.0
			var p: Vector2 = (keys[seg] as Vector2).lerp(keys[seg + 1], t)
			p.y += sin(t * PI) * 0.04 * (1.0 if seg == 0 else -1.0)
			out.append(center + p * size)
	out.append(center + (keys[2] as Vector2) * size)
	return out


## Tüy: {"outline": halka, "spine": çizgi, "barbs": [çizgiler]}. size = yarı yükseklik, rot = eğim (radyan)
static func feather(center: Vector2, size: float, rot := 0.6) -> Dictionary:
	var half := [Vector2(0.0, -1.0), Vector2(0.2, -0.72), Vector2(0.34, -0.36), Vector2(0.38, 0.02),
			Vector2(0.3, 0.42), Vector2(0.12, 0.78), Vector2(0.0, 0.88)]
	var outline := PackedVector2Array()
	for p: Vector2 in half:
		outline.append(p)
	for i in range(half.size() - 2, 0, -1):
		outline.append(Vector2(-(half[i] as Vector2).x, (half[i] as Vector2).y))
	var barbs: Array = []
	for y: float in [-0.55, -0.25, 0.05, 0.35]:
		var w := 0.3 * (1.0 - absf(y + 0.1) * 0.5)
		barbs.append(PackedVector2Array([Vector2(0.0, y + 0.1), Vector2(w, y - 0.16)]))
		barbs.append(PackedVector2Array([Vector2(0.0, y + 0.1), Vector2(-w, y - 0.16)]))
	var xf := func(p: Vector2) -> Vector2: return center + p.rotated(rot) * size
	var res := {"outline": PackedVector2Array(), "spine": PackedVector2Array(), "barbs": []}
	for p: Vector2 in outline:
		res["outline"].append(xf.call(p))
	res["spine"] = PackedVector2Array([xf.call(Vector2(0, 1.12)), xf.call(Vector2(0, -0.92))])
	for b: PackedVector2Array in barbs:
		res["barbs"].append(PackedVector2Array([xf.call(b[0]), xf.call(b[1])]))
	return res


# =====================================================================
# Çizim (CanvasItem)
# =====================================================================

static func stroke(ci: CanvasItem, pts: PackedVector2Array, color: Color, width := 3.0, caps := true) -> void:
	if pts.size() < 2:
		return
	ci.draw_polyline(pts, color, width, true)
	if caps and width >= 2.0:
		ci.draw_circle(pts[0], width * 0.5, color)
		ci.draw_circle(pts[pts.size() - 1], width * 0.5, color)


static func fill(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	pts = _clean(pts)
	if pts.size() >= 3 and color.a > 0.0:
		ci.draw_colored_polygon(pts, color)


## Çokgen için: sondaki tekrar noktasını at (daire halkası ilk noktada biter)
static func _clean(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() > 3 and pts[0].is_equal_approx(pts[pts.size() - 1]):
		return pts.slice(0, pts.size() - 1)
	return pts


## Elle çizilmiş daire/elips, DOLGU için: tam bir tur, üst üste binmez (stroke için circle_points kullan)
static func circle_poly(center: Vector2, radius: Vector2, wobble: float, seed_val: int, segs := 30) -> PackedVector2Array:
	return _clean(circle_points(center, radius, wobble, seed_val, segs, 1.0))


static func draw_feather(ci: CanvasItem, center: Vector2, size: float, rot := 0.6, paper := PAPER, ink := INK,
		width := 2.5, tint := SUN_LIGHT) -> void:
	var f := feather(center, size, rot)
	var o: PackedVector2Array = f["outline"]
	fill(ci, o, paper)
	# Alt yarısı boya taşmış gibi renkli
	var band := PackedVector2Array([center + Vector2(-size * 2.0, size * 0.05), center + Vector2(size * 2.0, size * 0.05),
			center + Vector2(size * 2.0, size * 2.0), center + Vector2(-size * 2.0, size * 2.0)])
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(o, band):
		fill(ci, piece, Color(tint, 0.75))
	for b: PackedVector2Array in f["barbs"]:
		stroke(ci, b, Color(ink, 0.7), maxf(width * 0.6, 1.2))
	stroke(ci, f["spine"], ink, width)
	var ring := o.duplicate()
	ring.append(o[0])
	stroke(ci, ring, ink, width)


# =====================================================================
# Çizim (StyleBox._draw içinde RenderingServer ile)
# =====================================================================

static func rid_fill(rid: RID, pts: PackedVector2Array, color: Color) -> void:
	pts = _clean(pts)
	if pts.size() >= 3 and color.a > 0.0:
		RenderingServer.canvas_item_add_polygon(rid, pts, PackedColorArray([color]))


static func rid_stroke(rid: RID, pts: PackedVector2Array, color: Color, width: float) -> void:
	if pts.size() >= 2 and color.a > 0.0:
		RenderingServer.canvas_item_add_polyline(rid, pts, PackedColorArray([color]), width, true)
