extends SceneTree
## Sonların ve ara sahnelerin piksel-art resimlerini kodla üretir (assets/cutscenes/*.png).
## Çalıştırma (oyun/ klasöründen):
##   godot --headless --path . -s res://tools/make_cutscene_art.gd            (hepsi)
##   godot --headless --path . -s res://tools/make_cutscene_art.gd -- gate    (sadece kapı; ad ile seçilir)
## Resimler 3x ölçekle çizilir (oyunun piksel ölçeği): 384x216 = tam ekran (1152x648).
## Her renk rampası sıcak/açık -> soğuk/koyu gider (ton kayması); ışık sol üstten gelir.
## Üretilen PNG'ler projeye eklenir; bu betik yalnızca onları yeniden üretmek ve değiştirmek içindir.

const PX := preload("res://tools/pixel_canvas.gd")
const OUT := "res://assets/cutscenes/"
const OUTLINE := Color8(0x18, 0x14, 0x25)   # PixelArt.OUTLINE: tileset'lerin en koyu rengi

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	var only: Array = OS.get_cmdline_user_args()
	var jobs := {
		"gate": _make_gate,
		"heaven": _make_heaven,
		"floor": _make_cloud_floor,
		"night": _make_night_village,
		"dawn": _make_dawn_village,
		"hell": _make_hell,
		"forest": _make_forest_dusk,
		"summit": _make_summit_night,
		"props": _make_props,
	}
	for k: String in jobs:
		if only.is_empty() or k in only:
			print("== ", k)
			rng.seed = 1234
			jobs[k].call()
	quit()


static func c(s: String) -> Color:
	return PX.hex(s)


## "#rrggbb" listesinden renk dizisi
static func ramp(list: Array) -> Array:
	var out := []
	for s: String in list:
		out.append(Color.html(s))
	return out


# =====================================================================
# Ortak şekiller
# =====================================================================

## Pürüzsüz tek boyutlu değer gürültüsü (tohumlu)
static func vnoise(x: float, seed_val: int) -> float:
	var i := floori(x)
	var f := x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_h(i, seed_val), _h(i + 1, seed_val), f)


static func _h(i: int, seed_val: int) -> float:
	var n := (i * 374761393 + seed_val * 668265263) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


## Işıklı bulut: üstü açık, altı gölgeli. ramp: [en açık, açık, orta, gölge, derin gölge]
func cloud(cv: PX, cx: int, cy: int, cw: int, ch: int, ramp5: Array, seed_val := 1) -> void:
	var mask := PX.new(cv.w, cv.h)
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_val
	var n := maxi(cw / 9, 3)
	for i in n:
		var t := (i + 0.5) / n
		var bump := sin(t * PI)
		var rad := ch * (0.28 + 0.34 * bump) * r2.randf_range(0.85, 1.15)
		var px_ := cx - cw / 2.0 + t * cw
		var py_ := cy - ch * 0.12 * bump + r2.randf_range(-ch * 0.06, ch * 0.06)
		mask.disc(px_, py_, rad, Color.WHITE)
	# düz alt kenar
	mask.rect(cx - cw / 2 + ch / 6, cy, cw - ch / 3, ch / 4, Color.WHITE)
	for x in range(maxi(cx - cw / 2 - 4, 0), mini(cx + cw / 2 + 4, cv.w)):
		var top := -1
		var bottom := -1
		for y in range(maxi(cy - ch, 0), mini(cy + ch, cv.h)):
			if mask.at(x, y).a > 0.0:
				if top < 0:
					top = y
				bottom = y
		if top < 0:
			continue
		var span := float(bottom - top + 1)
		for y in range(top, bottom + 1):
			if mask.at(x, y).a <= 0.0:
				continue
			var t := (y - top) / span
			t -= (cx - x) / float(cw) * 0.22     # solda daha açık, sağda daha koyu
			var thr := (float(PX.BAYER4[y % 4][x % 4]) + 0.5) / 16.0 * 0.12
			t += thr - 0.06
			var idx := 0
			if t < 0.10:
				idx = 0
			elif t < 0.42:
				idx = 1
			elif t < 0.72:
				idx = 2
			elif t < 0.92:
				idx = 3
			else:
				idx = 4
			cv.px(x, y, ramp5[idx])


## Dağ: tepe noktası ve iki yamaç; sol yamaç ışıklı. cols: lit, mid, shade, snow_lit, snow_shade
func mountain(cv: PX, x0: int, x1: int, base_y: int, peak_x: int, peak_y: int, cols: Dictionary, seed_val: int,
		snow_y := -1, jag := 5.0) -> void:
	for x in range(maxi(x0, 0), mini(x1, cv.w - 1) + 1):
		var t: float = float(x - x0) / float(peak_x - x0) if x <= peak_x else float(x1 - x) / float(x1 - peak_x)
		var ridge: float = lerpf(base_y, peak_y, clampf(t, 0.0, 1.0))
		ridge += (vnoise(x * 0.11, seed_val) - 0.5) * jag + (vnoise(x * 0.3, seed_val + 7) - 0.5) * jag * 0.5
		for y in range(int(ridge), base_y + 1):
			var depth := y - ridge
			var left := x <= peak_x + int((vnoise(y * 0.09, seed_val + 21) - 0.5) * 18.0)
			var snow: bool = snow_y >= 0 and y < snow_y + (vnoise(x * 0.2, seed_val + 3) - 0.5) * 8.0 + (depth * 0.0)
			var col: Color
			if snow:
				col = cols["snow_lit"] if left else cols["snow_shade"]
				if left and depth > 6.0 and (x + y) % 5 == 0:
					col = cols["snow_shade"]
			else:
				if left:
					col = cols["lit"] if depth < 5.0 + vnoise(x * 0.3, seed_val + 11) * 6.0 else cols["mid"]
				else:
					col = cols["shade"] if depth > 3.0 else cols["mid"]
				# yamaçta dikey çatlak / kaya çizgileri
				if depth > 8.0 and (x * 7 + y * 3 + seed_val) % 23 == 0:
					col = cols["shade"] if left else cols["mid"]
			cv.px(x, y, col)


func pine(cv: PX, x: int, base_y: int, ph: int, lit: Color, mid: Color, shade: Color) -> void:
	var tiers := maxi(ph / 7, 3)
	var tier_h := float(ph) / tiers
	cv.rect(x - 1, base_y - 3, 2, 3, shade)                      # gövde
	for i in tiers:
		var y_bottom := base_y - 3 - i * (tier_h * 0.78)
		var half := (ph * 0.30) * (1.0 - float(i) / tiers * 0.8) + 1.0
		var y_top := y_bottom - tier_h * 1.25
		for y in range(int(y_top), int(y_bottom) + 1):
			var k := (y - y_top) / maxf(y_bottom - y_top, 1.0)
			var hw := half * k
			for xx in range(int(x - hw), int(x + hw) + 1):
				var col := mid
				if xx < x - hw * 0.25:
					col = lit
				elif xx > x + hw * 0.35:
					col = shade
				if y > y_bottom - 2 and xx > x:
					col = shade
				cv.px(xx, y, col)


func house(cv: PX, x: int, base_y: int, hw: int, hh: int, wall: Array, roof: Array, win: Color, door: Color,
		snow := false, lit := true) -> void:
	# duvar: sol ışıklı, sağ gölge
	cv.rect(x - hw / 2, base_y - hh, hw, hh, wall[1])
	cv.rect(x - hw / 2, base_y - hh, maxi(hw / 4, 1), hh, wall[0])
	cv.rect(x + hw / 2 - maxi(hw / 4, 1), base_y - hh, maxi(hw / 4, 1), hh, wall[2])
	cv.hline(x - hw / 2, x + hw / 2 - 1, base_y - 1, wall[2])
	# çatı: üçgen, sol yüz ışıklı
	var rh := maxi(hw / 2, 5)
	var ry := base_y - hh
	for i in rh:
		var half := hw / 2 + 2 - int(float(i) * (hw / 2.0 + 2.0) / rh)
		var cc: Color = roof[1]
		cv.hline(x - half, x + half, ry - i, cc)
		cv.px(x - half, ry - i, roof[0])
		cv.px(x + half, ry - i, roof[2])
		if i % 3 == 1:
			cv.hline(x, x + half, ry - i, roof[2])
	cv.hline(x - hw / 2 - 2, x + hw / 2 + 1, ry, roof[2])
	if snow:
		for i in rh:
			var half2 := hw / 2 + 2 - int(float(i) * (hw / 2.0 + 2.0) / rh)
			cv.hline(x - half2 + 1, x + half2 - 1, ry - i, Color.html("#f4f7ff") if i > 1 else roof[1])
	# kapı ve pencere
	cv.rect(x - 1, base_y - maxi(hh / 3, 4), 3, maxi(hh / 3, 4), door)
	if hw >= 10:
		cv.rect(x + hw / 4 - 1, base_y - hh + hh / 4, 3, 3, win)
		if lit:
			cv.px(x + hw / 4, base_y - hh + hh / 4 + 3, Color(win, 0.55))
	if hw >= 14:
		cv.rect(x - hw / 3 - 1, base_y - hh + hh / 4, 3, 3, win)
	# baca
	cv.rect(x + hw / 4, ry - rh + 2, 2, 5, roof[2])


## Tepeler: sinüs toplamıyla dalgalı silüet, üst kenarda ince açık çizgi
func hills(cv: PX, base_y: int, amp: float, seed_val: int, body: Color, rim: Color, x0 := 0, x1 := -1, freq := 0.022) -> void:
	if x1 < 0:
		x1 = cv.w - 1
	for x in range(x0, x1 + 1):
		var top := base_y - amp * (0.5 + 0.5 * sin(x * freq + seed_val) * 0.7 + 0.3 * sin(x * freq * 2.3 + seed_val * 1.7))
		top += (vnoise(x * 0.15, seed_val) - 0.5) * 2.0
		for y in range(int(top), cv.h):
			cv.px(x, y, rim if y == int(top) else body)


func stars(cv: PX, n: int, y_max: int, seed_val := 5) -> void:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_val
	for i in n:
		var x := r2.randi() % cv.w
		var y := int(pow(r2.randf(), 1.4) * y_max)
		var k := r2.randf()
		var col := Color.html("#9fb2e8") if k < 0.6 else (Color.html("#e8f0ff") if k < 0.9 else Color.html("#ffe9a8"))
		cv.px(x, y, col)
		if k > 0.94:   # parlak yıldız: artı
			cv.px(x - 1, y, Color(col, 0.55))
			cv.px(x + 1, y, Color(col, 0.55))
			cv.px(x, y - 1, Color(col, 0.55))
			cv.px(x, y + 1, Color(col, 0.55))


## Yumuşak halka (yarı saydam), ay ve güneş için hale
func halo(cv: PX, cx: float, cy: float, r0: float, r1: float, col: Color) -> void:
	var steps := 5
	for s in steps:
		var rr := lerpf(r1, r0, float(s) / steps)
		for y in range(int(cy - rr) - 1, int(cy + rr) + 2):
			for x in range(int(cx - rr) - 1, int(cx + rr) + 2):
				if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= rr:
					var thr := (float(PX.BAYER4[y % 4][x % 4]) + 0.5) / 16.0
					if thr < col.a * (float(s + 1) / steps) * 1.4:
						cv.px(x, y, Color(col, 1.0))


# =====================================================================
# KAPI: çerçeve (sütunlar + kemer) ve kapı kanadı. Cennetin Kapısı
# =====================================================================

const MARBLE := ["#fffaf0", "#f0e4cb", "#d8c6a4", "#b09b7e"]       # açık -> koyu (sıcak -> soğuk)
const GOLD := ["#fff7c8", "#f8dc7c", "#e6b24e", "#c1862f", "#8e5b28"]
const GOLD_OUT := "#4a2f3a"


func _make_gate() -> void:
	_gate_frame(128, 148, 23).save(OUT + "gate_frame.png")
	var door := _gate_door(30, 80)
	door.save(OUT + "gate_door.png")
	# Level 3'teki kapı: 80x96 (3x = 240x288, Gate bölgesiyle aynı); kanatlar kapalı pişmiş
	var lvl := _gate_frame(80, 96, 14)
	var d := _gate_door(19, 52)
	var spec := _gate_layout(80, 96, 14)
	lvl.stamp(d, int(spec["open_l"]), int(spec["door_top"]))
	lvl.stamp(d, int(spec["open_r"]) - 19, int(spec["door_top"]), true)
	lvl.outline(Color.html(GOLD_OUT))
	lvl.save(OUT + "gate_level.png")


func _gate_layout(gw: int, gh: int, pw: int) -> Dictionary:
	var m := roundi(gw * 0.085)
	var steps := maxi(roundi(gh * 0.07), 4)
	var base_y := gh - steps
	var spring := roundi(gh * 0.37)
	return {
		"m": m, "steps": steps, "base_y": base_y, "spring": spring,
		"open_l": m + pw, "open_r": gw - m - pw, "door_top": spring + 3, "door_bottom": base_y - maxi(roundi(pw * 0.16), 2),
	}


func _gate_frame(gw: int, gh: int, pw: int) -> PX:
	var cv := PX.new(gw, gh)
	var s := _gate_layout(gw, gh, pw)
	var mar := ramp(MARBLE)
	var gold := ramp(GOLD)
	var m: int = s["m"]
	var base_y: int = s["base_y"]
	var spring: int = s["spring"]
	var cx := gw / 2.0
	var steps: int = s["steps"]
	# --- basamaklar
	cv.rect(2, base_y + steps / 2, gw - 4, steps - steps / 2, mar[2])
	cv.hline(2, gw - 3, base_y + steps / 2, mar[0])
	cv.rect(gw - 8, base_y + steps / 2 + 1, 6, steps - steps / 2 - 1, mar[3])
	cv.rect(m - 2, base_y, gw - 2 * m + 4, steps / 2, mar[1])
	cv.hline(m - 2, gw - m + 1, base_y, mar[0])
	cv.rect(gw - m - 5, base_y + 1, 6, steps / 2 - 1, mar[3])
	# --- sütunlar (oluklu), iki yanda
	var cap_h := maxi(roundi(pw * 0.36), 4)
	var col_top := spring + cap_h
	var col_bot := base_y - maxi(roundi(pw * 0.2), 3)
	for side in 2:
		var x0 := m if side == 0 else gw - m - pw
		for y in range(col_top, col_bot):
			for i in pw:
				var tone := 1
				if i < pw * 0.28:
					tone = 0
				elif i > pw * 0.72:
					tone = 3
				elif i > pw * 0.5:
					tone = 2
				# oluklar: koyu çizgi + yanında açık çizgi
				var fl := i % maxi(pw / 4, 3)
				if fl == 0 and i > 0 and i < pw - 1:
					tone = mini(tone + 1, 3)
				elif fl == 1 and i < pw - 2:
					tone = maxi(tone - 1, 0)
				cv.px(x0 + i, y, mar[tone])
		# altın bantlar: başlığın altı ve tabanın üstü
		for yy: int in [col_top, col_bot - 3]:
			cv.rect(x0 - 1, yy, pw + 2, 3, gold[2])
			cv.hline(x0 - 1, x0 + pw, yy, gold[0])
			cv.hline(x0 + pw - 2, x0 + pw, yy + 1, gold[3])
			cv.hline(x0 - 1, x0 + pw, yy + 2, gold[3])
		# kaide
		cv.rect(x0 - 3, col_bot, pw + 6, base_y - col_bot, mar[2])
		cv.hline(x0 - 3, x0 + pw + 2, col_bot, mar[0])
		cv.rect(x0 + pw - 2, col_bot + 1, 5, base_y - col_bot - 1, mar[3])
		# başlık: altın, volütler
		cv.rect(x0 - 5, spring, pw + 10, cap_h, gold[1])
		cv.hline(x0 - 5, x0 + pw + 4, spring, gold[0])
		cv.hline(x0 - 5, x0 + pw + 4, spring + cap_h - 1, gold[3])
		cv.rect(x0 + pw + 2, spring + 1, 3, cap_h - 2, gold[2])
		cv.disc(x0 - 2.0, spring + cap_h / 2.0, cap_h / 2.3, gold[2])
		cv.disc(x0 + pw + 2.0, spring + cap_h / 2.0, cap_h / 2.3, gold[3])
		cv.px(x0 - 2, spring + cap_h / 2, gold[4])
		cv.px(x0 + pw + 2, spring + cap_h / 2, gold[4])
	# --- kemer: kalın halka, ışık sol üstten
	var rx := cx - maxi(m - 4, 2) - 1.0
	var ry := float(spring) - 4.0
	var thick := maxi(roundi(pw * 0.62), 6)
	var inner_rx := rx - thick
	var inner_ry := ry - thick * 0.95
	for y in range(0, spring + 1):
		for x in gw:
			var dx := x + 0.5 - cx
			var dy := y + 0.5 - float(spring)
			var o := Vector2(dx / rx, dy / ry).length()
			var inn := Vector2(dx / inner_rx, dy / inner_ry).length()
			if o <= 1.0 and inn > 1.0:
				var nx := dx / rx
				var ny := dy / ry
				var light := -(nx * 0.65 + ny * 0.75)
				var tone := 3
				if light > 0.5:
					tone = 0
				elif light > 0.0:
					tone = 1
				elif light > -0.5:
					tone = 2
				# kenar süsü: dış kenara altın şerit, iç kenara ince altın
				var col: Color = mar[tone]
				if o > 0.90:
					col = gold[1] if light > -0.2 else gold[3]
				elif inn < 1.07:
					col = gold[2] if light > -0.2 else gold[4]
				cv.px(x, y, col)
	# kemer süs noktaları (orta halkada eşit aralıkla)
	var steps_n := 9
	for i in steps_n:
		var a := PI + PI * (i + 0.5) / steps_n
		var mid_r := (1.0 + inner_rx / rx) / 2.0
		var px_ := cx + cos(a) * rx * mid_r
		var py_ := spring + sin(a) * ry * mid_r
		cv.disc(px_, py_, 1.3, gold[1])
		cv.px(int(px_), int(py_), gold[0])
	# anahtar taşı + güneş
	var kx := int(cx)
	var ky := int(spring - ry) + 1
	cv.poly(PackedVector2Array([Vector2(kx - 6, ky), Vector2(kx + 7, ky), Vector2(kx + 5, ky + 13), Vector2(kx - 4, ky + 13)]), gold[1])
	cv.hline(kx - 6, kx + 6, ky, gold[0])
	cv.vline(kx - 5, ky, ky + 12, gold[0])
	cv.vline(kx + 5, ky + 1, ky + 12, gold[3])
	cv.disc(kx + 0.5, ky + 6.0, 3.5, gold[0])
	cv.disc(kx + 0.5, ky + 6.0, 2.0, gold[2])
	for i in 8:
		var a2 := TAU * i / 8.0
		cv.px(kx + roundi(cos(a2) * 5.5), ky + 6 + roundi(sin(a2) * 5.5), gold[3])
	# --- kemer içi (kapı kanatlarının üstü): altın-krem ışın deseni
	var door_top: int = s["door_top"]
	for y in range(0, door_top):
		for x in gw:
			var dx2 := x + 0.5 - cx
			var dy2 := y + 0.5 - float(spring)
			if Vector2(dx2 / inner_rx, dy2 / inner_ry).length() <= 1.0:
				var rr := Vector2(dx2, dy2 + 6.0).length() / inner_rx
				var ang := atan2(dy2 + 6.0, dx2)
				var ray := (int(floor((ang + PI) / PI * 9.0)) % 2) == 0
				var t := clampf(rr, 0.0, 1.0)
				var thr := (float(PX.BAYER4[y % 4][x % 4]) + 0.5) / 16.0
				var tone := 0 if (t * 1.3 + (0.15 if ray else 0.0)) < thr + 0.25 else 1
				cv.px(x, y, mar[0] if tone == 0 else gold[0] if ray else gold[1])
	cv.outline(Color.html(GOLD_OUT))
	return cv


func _gate_door(dw: int, dh: int) -> PX:
	var cv := PX.new(dw, dh)
	var mar := ramp(MARBLE)
	var gold := ramp(GOLD)
	# gövde: sol (menteşe) açık, orta krem, iç kenar gölge
	cv.rect(0, 0, dw, dh, mar[1])
	cv.rect(0, 0, maxi(dw / 5, 2), dh, mar[0])
	cv.rect(dw - maxi(dw / 6, 2), 0, maxi(dw / 6, 2), dh, mar[2])
	# menteşe tarafı altın çerçeve, iç kenarda altın şerit
	cv.rect(0, 0, 2, dh, gold[2])
	cv.vline(0, 0, dh - 1, gold[0])
	cv.rect(dw - 3, 0, 3, dh, gold[2])
	cv.vline(dw - 1, 0, dh - 1, gold[3])
	cv.hline(0, dw - 1, 0, gold[0])
	cv.hline(0, dw - 1, dh - 1, gold[3])
	# iki kabartma bölme
	var pad := maxi(dw / 6, 3)
	var ph1 := int(dh * 0.38)
	for i in 2:
		var y0 := pad if i == 0 else pad + ph1 + pad - 1
		var ph := ph1 if i == 0 else dh - y0 - pad
		cv.rect(pad, y0, dw - 2 * pad, ph, mar[2])
		cv.rect(pad + 1, y0 + 1, dw - 2 * pad - 2, ph - 2, mar[1])
		cv.hline(pad, dw - pad - 1, y0, gold[1])
		cv.hline(pad, dw - pad - 1, y0 + ph - 1, gold[3])
		cv.vline(pad, y0, y0 + ph - 1, gold[1])
		cv.vline(dw - pad - 1, y0, y0 + ph - 1, gold[3])
		# bölme içi: güneş ve ışınlar
		var sx := dw / 2
		var sy := y0 + ph / 2
		cv.disc(sx, sy, 3.0, gold[1])
		cv.disc(sx - 0.5, sy - 0.5, 1.5, gold[0])
		for k in 8:
			var a := TAU * k / 8.0
			cv.px(sx + roundi(cos(a) * 5.0), sy + roundi(sin(a) * 5.0), gold[2])
	# tokmak
	cv.disc(dw - 6, dh / 2, 2.5, gold[2])
	cv.px(dw - 7, dh / 2 - 1, gold[0])
	cv.px(dw - 5, dh / 2 + 1, gold[4])
	return cv


# =====================================================================
# CENNET: gökyüzü, yüzen adalar, bulut zemini
# =====================================================================

const SKY_HEAVEN := ["#6f82dc", "#8794e6", "#a4a9ee", "#c4bff2", "#e6d6f0", "#f8e2dc", "#ffebc6"]
const CLOUD_NEAR := ["#ffffff", "#fdf6ff", "#efe6fb", "#d9cdf0", "#bfb2e4"]
const CLOUD_FAR := ["#f6effb", "#ebe2f7", "#ded4f1", "#d0c6ea", "#c2b8e2"]


func island(cv: PX, cx: int, cy: int, iw: int, rock: Array, grass: Color, temple: bool) -> void:
	var depth := int(iw * 0.55)
	# altı: ters koni, sol yüz açık, sağ yüz koyu; kenar pürüzlü
	for y in range(0, depth):
		var t := float(y) / depth
		var half := iw / 2.0 * (1.0 - t * 0.92) + (vnoise(y * 0.4, cx) - 0.5) * 3.0
		for x in range(int(cx - half), int(cx + half) + 1):
			var k := (x - (cx - half)) / maxf(half * 2.0, 1.0)
			var tone := 0 if k < 0.28 else (1 if k < 0.62 else 2)
			if (x + y) % 6 == 0 and tone > 0:
				tone -= 1
			cv.px(x, cy + 2 + y, rock[tone])
	# üstü: çim
	for x in range(cx - iw / 2, cx + iw / 2 + 1):
		var e := absf(float(x - cx)) / (iw / 2.0)
		var top := cy - int(sqrt(maxf(1.0 - e * e, 0.0)) * 3.0)
		for y in range(top, cy + 3):
			cv.px(x, y, grass if y > top else grass.lightened(0.18))
	if temple:
		var tx := cx - 2
		cv.rect(tx - 7, cy - 12, 14, 2, rock[0])
		for i in 4:
			cv.rect(tx - 6 + i * 4, cy - 10, 2, 8, rock[0] if i < 2 else rock[1])
		cv.poly(PackedVector2Array([Vector2(tx - 9, cy - 12), Vector2(tx, cy - 19), Vector2(tx + 9, cy - 12)]), Color.html("#e9c86a"))
		cv.px(tx, cy - 20, Color.html("#fff3b0"))


func _make_heaven() -> void:
	var cv := PX.new(384, 216)
	cv.grad_v(0, 0, 384, 216, ramp(SKY_HEAVEN), true, 0.0)
	var far := ramp(CLOUD_FAR)
	var near := ramp(CLOUD_NEAR)
	# uzak bulut bantları
	for i in 9:
		cloud(cv, rng.randi_range(0, 384), rng.randi_range(88, 150), rng.randi_range(90, 150), rng.randi_range(16, 24), far, 20 + i)
	# yüzen adalar (uzak: soluk lavanta kaya)
	var rock_far := ramp(["#a79fcf", "#8e86bd", "#7a72a8"])
	island(cv, 58, 64, 54, rock_far, Color.html("#b7d6b0"), true)
	island(cv, 318, 46, 44, rock_far, Color.html("#b7d6b0"), false)
	island(cv, 214, 92, 28, rock_far, Color.html("#b7d6b0"), false)
	island(cv, 150, 38, 20, rock_far, Color.html("#b7d6b0"), false)
	# yakın bulutlar (zeminin arkasında kalacak kadar aşağıda)
	cloud(cv, 40, 168, 150, 40, near, 61)
	cloud(cv, 350, 172, 160, 44, near, 62)
	cloud(cv, 196, 190, 220, 36, near, 63)
	# küçük parıltılar
	for i in 26:
		var x := rng.randi_range(0, 383)
		var y := rng.randi_range(6, 120)
		cv.px(x, y, Color(1, 1, 1, 0.8))
	cv.save(OUT + "heaven_sky.png")


func _make_cloud_floor() -> void:
	# İki yarım: kötü sonda ortadan ayrılabilsin diye. Üst kenar (kabarcıklı) 507. pikselde başlar
	for half in 2:
		var cv := PX.new(192, 48)
		var r2 := RandomNumberGenerator.new()
		r2.seed = 40 + half
		var mask := PX.new(192, 48)
		mask.rect(0, 12, 192, 36, Color.WHITE)
		var x := -4
		while x < 200:
			var rad := r2.randf_range(6.0, 11.0)
			mask.disc(x, 12.0 - rad * 0.2, rad, Color.WHITE)
			x += int(rad * 1.3)
		var cr := ramp(["#ffffff", "#f9f2ff", "#e9def7", "#d2c6ec", "#b6a8de"])
		for xx in 192:
			var top := -1
			for yy in 48:
				if mask.at(xx, yy).a > 0.0:
					top = yy
					break
			if top < 0:
				continue
			for yy in range(top, 48):
				var d := yy - top
				var thr := (float(PX.BAYER4[yy % 4][xx % 4]) + 0.5) / 16.0
				var t := d / 34.0
				var i := mini(int(t * 4.0 + thr * 0.9), 4)
				cv.px(xx, yy, cr[i])
		# birkaç kıvrım çizgisi (bulut dokusu)
		for k in 9:
			var lx := r2.randi_range(6, 170)
			var ly := r2.randi_range(18, 40)
			var ll := r2.randi_range(8, 20)
			for i in ll:
				cv.px(lx + i, ly + int(sin(i * 0.4) * 1.5), cr[3])
		cv.save(OUT + "cloud_floor_%s.png" % ("l" if half == 0 else "r"))


# =====================================================================
# GECE ve SABAH KÖYÜ, CEHENNEM
# =====================================================================

func moon(cv: PX, cx: int, cy: int, r: int) -> void:
	var tones := ramp(["#fffbe0", "#f3e8b8", "#d9cc98", "#b9ad7c"])
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			var d := Vector2(x + 0.5 - cx, y + 0.5 - cy)
			if d.length() > r:
				continue
			var light := -(d.x * 0.7 + d.y * 0.7) / r
			var tone := 3
			if light > 0.55:
				tone = 0
			elif light > 0.1:
				tone = 1
			elif light > -0.45:
				tone = 2
			cv.px(x, y, tones[tone])
	for cr: Vector3 in [Vector3(-3, -2, 2.2), Vector3(3, 3, 1.8), Vector3(-1, 5, 1.4), Vector3(4, -4, 1.2)]:
		cv.disc(cx + cr.x, cy + cr.y, cr.z, tones[2])
		cv.disc(cx + cr.x - 0.6, cy + cr.y - 0.6, cr.z * 0.5, tones[1])


func church(cv: PX, x: int, base_y: int, wall: Array, roof: Array, win: Color) -> void:
	cv.rect(x - 14, base_y - 18, 28, 18, wall[1])
	cv.rect(x - 14, base_y - 18, 6, 18, wall[0])
	cv.rect(x + 8, base_y - 18, 6, 18, wall[2])
	for i in 10:
		var half := 16 - i * 16 / 10
		cv.hline(x - half, x + half, base_y - 18 - i, roof[1])
		cv.px(x - half, base_y - 18 - i, roof[0])
		cv.px(x + half, base_y - 18 - i, roof[2])
	# kule
	cv.rect(x + 14, base_y - 40, 10, 40, wall[1])
	cv.rect(x + 14, base_y - 40, 3, 40, wall[0])
	cv.rect(x + 21, base_y - 40, 3, 40, wall[2])
	for i in 12:
		var half2 := 6 - i / 2
		cv.hline(x + 19 - half2, x + 19 + half2, base_y - 40 - i, roof[1])
		cv.px(x + 19 - half2, base_y - 40 - i, roof[0])
		cv.px(x + 19 + half2, base_y - 40 - i, roof[2])
	cv.vline(x + 19, base_y - 58, base_y - 50, roof[2])
	cv.hline(x + 17, x + 21, base_y - 55, roof[2])
	cv.rect(x + 17, base_y - 34, 4, 6, win)
	cv.rect(x - 6, base_y - 12, 4, 7, win)
	cv.rect(x + 2, base_y - 12, 4, 7, win)
	cv.rect(x - 1, base_y - 8, 3, 8, roof[2])


func _make_night_village() -> void:
	var cv := PX.new(384, 216)
	cv.grad_v(0, 0, 384, 216, ramp(["#070a24", "#0d1236", "#141b4c", "#1d2760", "#2a3676", "#3d4a8c"]), true, -0.05)
	stars(cv, 120, 120, 9)
	halo(cv, 70, 40, 15, 36, Color(0.78, 0.84, 1.0, 0.3))
	moon(cv, 70, 40, 13)
	# uzak tepeler ve çamlar
	hills(cv, 142, 28, 3, c("#18204f"), c("#2c3872"), 0, 383, 0.017)
	for i in 14:
		var px_ := 14 + i * 27 + rng.randi_range(-6, 6)
		pine(cv, px_, 138 + rng.randi_range(0, 6), rng.randi_range(14, 22), c("#202a62"), c("#18204f"), c("#121846"))
	hills(cv, 168, 22, 8, c("#101842"), c("#25306a"), 0, 383, 0.026)
	var wall := ramp(["#4a5aa8", "#2f3a7c", "#222b62"])
	var roof := ramp(["#3a4590", "#1d2358", "#141944"])
	var win := Color.html("#ffd36a")
	var spec := [[40, 8, 30, 20], [78, 7, 24, 16], [112, 6, 28, 18], [250, 9, 32, 20], [292, 8, 26, 18], [330, 7, 30, 16], [360, 6, 22, 14]]
	for sp: Array in spec:
		house(cv, sp[0], 176 + sp[1], sp[2], sp[3], wall, roof, win, Color.html("#141944"))
	church(cv, 178, 184, wall, roof, win)
	for i in 5:
		pine(cv, 140 + i * 6, 186 + (i % 2) * 2, rng.randi_range(18, 26), c("#1c2658"), c("#141b48"), c("#0e1438"))
	# zemin: koyu çayır, patika
	cv.grad_v(0, 186, 384, 30, ramp(["#17285a", "#12204a", "#0d1838"]), true, 0.0)
	for i in 70:
		var gx := rng.randi_range(0, 383)
		var gy := rng.randi_range(190, 214)
		cv.px(gx, gy, c("#26397a"))
		cv.px(gx, gy - 1, c("#26397a"))
	for y in range(188, 216):
		var half := 6 + (y - 188) * 0.9
		for x in range(int(192 - half), int(192 + half)):
			if (x + y) % 3 != 0:
				cv.px(x, y, c("#2a3a70"))
	# ateşböcekleri
	for i in 12:
		var fx := rng.randi_range(10, 370)
		var fy := rng.randi_range(150, 205)
		cv.px(fx, fy, c("#ffe58a"))
		cv.px(fx + 1, fy, Color(1.0, 0.9, 0.5, 0.45))
	cv.save(OUT + "night_village.png")


func _make_dawn_village() -> void:
	var cv := PX.new(384, 216)
	cv.grad_v(0, 0, 384, 190, ramp(["#6a7ab8", "#8890c6", "#b098c4", "#d99db4", "#f2a8a0", "#ffbe98", "#ffdca6"]), true, 0.0)
	# güneş: ufukta, tepelerin arkasında
	halo(cv, 270, 150, 18, 60, Color(1.0, 0.85, 0.55, 0.4))
	cv.disc(270, 150, 15, c("#fff4c8"))
	cv.disc(269, 149, 12, c("#fffbe4"))
	# ince bulutlar
	var cl := ramp(["#ffe9e0", "#ffd6d0", "#f6bfc2", "#e2a8b6", "#cc93aa"])
	cloud(cv, 80, 54, 110, 16, cl, 71)
	cloud(cv, 300, 34, 90, 14, cl, 72)
	cloud(cv, 190, 90, 120, 14, cl, 73)
	hills(cv, 156, 26, 2, c("#8a8fb6"), c("#b9a8c4"), 0, 383, 0.016)
	hills(cv, 172, 20, 6, c("#6f7fa0"), c("#9aa6c0"), 0, 383, 0.024)
	var wall := ramp(["#f0d2b0", "#d4b090", "#a98672"])
	var roof := ramp(["#c9715c", "#a45a4a", "#7c4040"])
	var win := Color.html("#fff2c4")
	for sp: Array in [[34, 8, 32, 22], [74, 8, 26, 18], [112, 7, 30, 20], [322, 9, 34, 22], [356, 7, 24, 16]]:
		house(cv, sp[0], 178 + sp[1], sp[2], sp[3], wall, roof, win, Color.html("#7c4040"), false, false)
	church(cv, 178, 184, wall, roof, win)
	# çimen: üç tonlu çayır
	cv.grad_v(0, 186, 384, 30, ramp(["#86b66e", "#6ca05c", "#548a4f", "#437549"]), true, 0.0)
	for i in 90:
		var gx := rng.randi_range(0, 383)
		var gy := rng.randi_range(188, 214)
		cv.px(gx, gy, c("#a3cf86"))
		cv.px(gx, gy - 1, c("#a3cf86"))
	# çiçekler
	for i in 36:
		var fx := rng.randi_range(0, 383)
		var fy := rng.randi_range(192, 214)
		var cols := ["#ffd0e0", "#fff2a0", "#ffffff", "#ffb48a"]
		cv.px(fx, fy, c(cols[rng.randi() % cols.size()]))
	# patika
	for y in range(188, 216):
		var half := 5 + (y - 188) * 0.8
		for x in range(int(192 - half), int(192 + half)):
			if (x * 3 + y) % 4 != 0:
				cv.px(x, y, c("#caa77a"))
	cv.save(OUT + "dawn_village.png")


func _make_hell() -> void:
	var cv := PX.new(384, 216)
	cv.grad_v(0, 0, 384, 216, ramp(["#08020a", "#19040f", "#33080f", "#5e1310", "#90250f", "#c8481a"]), true, -0.05)
	# lav gölü ufukta (kayalıkların arkasında): sıcak, parlak bir bant ve üstünde ısı parıltısı
	halo(cv, 192, 170, 20, 110, Color(1.0, 0.42, 0.14, 0.32))
	cv.grad_v(0, 158, 384, 16, ramp(["#ff6a1f", "#ffa23a", "#ffd25c", "#ff8a2a"]), true, 0.0)
	for i in 70:
		var lx := rng.randi_range(0, 370)
		var ly := rng.randi_range(160, 172)
		cv.hline(lx, lx + rng.randi_range(3, 10), ly, c("#fff0a0"))
	# kayalıklar: iki sıra, kenarda kor ışığı; tabanları lav gölünde biter
	for layer in 2:
		var base := 168 + layer * 3
		var body := c("#2a0c14") if layer == 0 else c("#18080f")
		var peak_x := rng.randi_range(-10, 10)
		while peak_x < 396:
			var ph := rng.randi_range(22, 62) - layer * 12
			var wd := rng.randi_range(18, 34)
			for xx in range(peak_x - wd, peak_x + wd):
				var k := 1.0 - absf(float(xx - peak_x)) / wd
				var top := base - int(ph * k)
				for yy in range(top, base + 1):
					cv.px(xx, yy, body)
				cv.px(xx, top, c("#a8481f") if xx < peak_x else c("#4a1a1c"))
				if layer == 0 and xx < peak_x and top + 1 <= base:
					cv.px(xx, top + 1, c("#5a1e1c"))
			peak_x += rng.randi_range(22, 44)
	# yukarıdan sarkan sivri kayalar (kalın), kenarları kor ışıklı
	for i in 11:
		var sx := rng.randi_range(0, 383)
		var sh := rng.randi_range(16, 44)
		var sw := rng.randi_range(7, 14)
		for k in sh:
			var half := int(sw * pow(1.0 - float(k) / sh, 0.8))
			cv.hline(sx - half, sx + half, k, c("#12060c"))
			cv.px(sx - half, k, c("#5a1e1c"))
	# zemin: koyu kaya platform (karakterlerin bastığı yer), çatlaklarda lav
	for y in range(173, 216):
		for x in 384:
			var thr := float(PX.BAYER4[y % 4][x % 4]) / 16.0
			cv.px(x, y, c("#1c0a12") if ((y - 173) < 3 or thr >= 0.6) else c("#150812"))
	cv.hline(0, 383, 173, c("#c45a2a"))
	cv.hline(0, 383, 174, c("#5a2420"))
	for i in 9:
		var kx := rng.randi_range(0, 380)
		var ky := 180
		for s2 in rng.randi_range(14, 30):
			kx += rng.randi_range(-1, 2)
			ky += 1
			cv.px(kx, ky, c("#ff8a2e"))
			cv.px(kx + 1, ky, c("#ffc255"))
	# kıvılcımlar
	for i in 30:
		cv.px(rng.randi_range(0, 383), rng.randi_range(40, 170), c("#ff9a3a") if rng.randf() < 0.6 else c("#ffd25c"))
	cv.save(OUT + "hell.png")


# =====================================================================
# ARA SAHNELER: orman akşamı ve zirve gecesi (cutscene.tscn)
# =====================================================================

func _make_forest_dusk() -> void:
	var cv := PX.new(384, 216)
	cv.grad_v(0, 0, 384, 190, ramp(["#241c4a", "#3a2c68", "#5e3d7e", "#94507e", "#c86a78", "#e8906c", "#f7bc7e"]), true, 0.0)
	stars(cv, 26, 50, 3)
	halo(cv, 330, 138, 12, 46, Color(1.0, 0.7, 0.4, 0.35))
	var mc := {"lit": c("#a47aa8"), "mid": c("#6a4c8c"), "shade": c("#47346e"), "snow_lit": c("#ffe4cc"), "snow_shade": c("#c9a8c8")}
	mountain(cv, 190, 384, 172, 300, 36, mc, 5, 72, 5.0)
	var far := {"lit": c("#6d5a98"), "mid": c("#514580"), "shade": c("#3c3468"), "snow_lit": c("#e8cfd8"), "snow_shade": c("#a994b8")}
	mountain(cv, 120, 250, 172, 188, 86, far, 9, 104, 4.0)
	hills(cv, 160, 16, 4, c("#3a3468"), c("#5a4a86"), 0, 383, 0.02)
	# çam ormanı: üç sıra, uzaktan yakına koyulaşır
	for row in 3:
		var base := 160 + row * 8
		var lit: String = ["#4b4a84", "#2f3c5a", "#1f3248"][row]
		var mid: String = ["#3a3a70", "#243448", "#182838"][row]
		var sh: String = ["#2c2c5c", "#1a2a3c", "#122030"][row]
		var x := -6 + row * 7
		while x < 400:
			pine(cv, x, base + rng.randi_range(0, 4), rng.randi_range(22, 40) - row * 3, c(lit), c(mid), c(sh))
			x += rng.randi_range(14, 24)
	# zemin: akşam otu ve patika
	cv.grad_v(0, 173, 384, 43, ramp(["#4f7a4a", "#3e6642", "#2e5238", "#24422f"]), true, 0.0)
	cv.hline(0, 383, 173, c("#7aa862"))
	for i in 140:
		var gx := rng.randi_range(0, 383)
		var gy := rng.randi_range(176, 214)
		cv.px(gx, gy, c("#6f9a58"))
		cv.px(gx, gy - 1, c("#6f9a58"))
	for y in range(176, 216):
		var half := 40 + (y - 176) * 2
		for x in range(192 - half, 192 + half):
			if (x * 5 + y * 3) % 7 < 3:
				cv.px(x, y, c("#8a7a58"))
	# yakın çalılar
	for bx: int in [20, 110, 250, 350]:
		cv.disc(bx, 178, 7, c("#2a5236"))
		cv.disc(bx - 2, 176, 5, c("#3e7a48"))
		cv.disc(bx + 6, 179, 5, c("#24472f"))
	cv.save(OUT + "forest_dusk.png")


func _make_summit_night() -> void:
	var cv := PX.new(384, 216)
	cv.grad_v(0, 0, 384, 190, ramp(["#04061c", "#080c2a", "#0e1540", "#162058", "#233070", "#38468c"]), true, 0.0)
	stars(cv, 150, 140, 21)
	# samanyolu: çapraz, soluk bir dither bandı
	for y in 140:
		for x in 384:
			var d := absf((x * 0.5 + y) - 150.0)
			if d < 14.0 and (x + y) % 3 == 0 and rng.randf() < 0.5:
				cv.px(x, y, Color(0.75, 0.82, 1.0, 0.35))
	halo(cv, 330, 40, 6, 22, Color(0.8, 0.88, 1.0, 0.25))
	moon(cv, 330, 40, 6)
	var far := {"lit": c("#4a5aa0"), "mid": c("#34427e"), "shade": c("#262f62"), "snow_lit": c("#c9d8ff"), "snow_shade": c("#8a9ccf")}
	mountain(cv, 190, 384, 176, 300, 98, far, 4, 130, 5.0)
	mountain(cv, 80, 250, 176, 160, 120, far, 8, 142, 4.0)
	var near := {"lit": c("#6376b8"), "mid": c("#42538f"), "shade": c("#2d3a6c"), "snow_lit": c("#eaf2ff"), "snow_shade": c("#9fb2e0")}
	mountain(cv, -80, 240, 176, 70, 62, near, 12, 108, 6.0)
	# karlı zirve platosu (karakterlerin bastığı yer)
	cv.grad_v(0, 173, 384, 43, ramp(["#f4f8ff", "#d6e2fb", "#aebfe8", "#8497cc"]), true, 0.0)
	cv.hline(0, 383, 173, c("#ffffff"))
	for i in 90:
		var gx := rng.randi_range(0, 383)
		var gy := rng.randi_range(176, 214)
		cv.px(gx, gy, c("#ffffff"))
		cv.px(gx + 1, gy, c("#c4d4f4"))
	for i in 6:
		var rx := rng.randi_range(10, 370)
		cv.ellipse(rx, 182 + rng.randi_range(0, 20), rng.randi_range(5, 9), 3, c("#7c8fc4"))
	cv.save(OUT + "summit_night.png")


# =====================================================================
# Küçük parçalar: ışık basamağı, büyük tüy, zincir
# =====================================================================

func _make_props() -> void:
	# ışıktan basamak: parlak çekirdek, yumuşak kenar
	var st := PX.new(22, 9)
	st.rect(2, 3, 18, 4, c("#fff4c0"))
	st.hline(2, 19, 3, c("#ffffff"))
	st.hline(3, 19, 6, c("#f3c866"))
	st.hline(1, 20, 4, c("#fff0b0"))
	st.px(0, 4, Color(1.0, 0.95, 0.7, 0.5))
	st.px(21, 4, Color(1.0, 0.95, 0.7, 0.5))
	st.hline(3, 18, 2, Color(1.0, 0.95, 0.7, 0.5))
	st.hline(3, 18, 7, Color(1.0, 0.85, 0.5, 0.5))
	st.save(OUT + "light_step.png")
	# büyük tüy (yerde yatan): gövde çapraz, iki yanda tarak
	var ft := PX.new(18, 38)
	var feath := ramp(["#fffdf0", "#f6ecd2", "#e4d2a6", "#c4a872"])
	for y in 36:
		var t := y / 35.0
		var half := 7.0 * pow(sin(t * PI), 0.8)
		var xs := 9 + int(sin(t * 1.6) * 1.0)
		for x in range(int(xs - half), int(xs + half) + 1):
			var k := (x - (xs - half)) / maxf(half * 2.0, 1.0)
			var tone := 0 if k < 0.3 else (1 if k < 0.7 else 2)
			if (x + y) % 4 == 0 and tone > 0:
				tone -= 1
			ft.px(x, y + 1, feath[tone])
		ft.px(xs, y + 1, feath[3])
	ft.vline(9, 33, 37, feath[3])
	ft.outline(OUTLINE)
	ft.save(OUT + "feather_big.png")
	# zincir: iki halka (dikey, yatay), tekrar edilir
	var ch := PX.new(8, 20)
	var iron := ramp(["#7a6a70", "#4a3c46", "#2c2230"])
	for yy in range(0, 9):
		ch.px(2, yy + 1, iron[1])
		ch.px(5, yy + 1, iron[1])
	ch.hline(3, 4, 0, iron[0])
	ch.hline(3, 4, 10, iron[2])
	ch.px(2, 1, iron[0])
	ch.hline(1, 6, 11, iron[1])
	ch.hline(1, 6, 18, iron[2])
	ch.vline(1, 12, 17, iron[0])
	ch.vline(6, 12, 17, iron[2])
	ch.hline(2, 5, 13, iron[1])
	ch.save(OUT + "chain.png")
