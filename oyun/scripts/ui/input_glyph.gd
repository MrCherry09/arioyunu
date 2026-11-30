class_name InputGlyph
extends Control
## Tek bir tuşun / kol düğmesinin küçük çizimi: klavye tuşu, A/B/X/Y yüz düğmeleri, omuz ve tetik
## düğmeleri, analog çubuk, yön tuşları. El çizimi (kâğıt + mürekkep) stilinde.
## Hangi tuşun çizileceği InputMap'ten okunur (bkz. for_action): tuş atamaları değişirse ipuçları da değişir.

enum Kind { KEY, FACE, SHOULDER, STICK, DPAD, SYSTEM }

## Yüz düğmeleri (Xbox adlarıyla): A yeşil, B kırmızı, X mavi, Y sarı
const FACE_COLORS := {"A": Color("8fd8a9"), "B": Color("f08a78"), "X": Color("86b9ee"), "Y": Color("f6cf6a")}
## Yön okları olan tuşlar: metin yerine üçgen çizilir
const ARROWS := {"Left": Vector2.LEFT, "Right": Vector2.RIGHT, "Up": Vector2.UP, "Down": Vector2.DOWN}
const KEY_NAMES := {"Escape": "Esc", "PageDown": "PgDn", "PageUp": "PgUp", "Enter": "Enter",
		"Space": "Space", "Shift": "Shift", "Ctrl": "Ctrl", "BackSpace": "Bksp"}

var kind := Kind.KEY
var text := ""
var dir := Vector2.ZERO        ## Çubuk / yön tuşu yönü (sıfır: yön yok)
var both_ways := false          ## Çubuk: iki yöne de ok (sağ-sol yürüme)
var h := 30.0                   ## Yükseklik


## Eylem için glif. pad: kol mu klavye mi?
static func for_action(action: String, pad: bool, height := 30.0) -> InputGlyph:
	var g := InputGlyph.new()
	g.h = height
	var ev := event_for(action, pad)
	if ev == null:
		g.text = "?"
	else:
		g.set_event(ev)
	g._fit()
	return g


## Sağ-sol hareket için tek çubuk glifi
static func stick_both(height := 30.0) -> InputGlyph:
	var g := InputGlyph.new()
	g.h = height
	g.kind = Kind.STICK
	g.text = "L"
	g.both_ways = true
	g._fit()
	return g


## Eylemin gösterilecek tuşu: klavyede ilk tuş; kolda hareket için çubuk, diğerlerinde düğme öncelikli
static func event_for(action: String, pad: bool) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	var events := InputMap.action_get_events(action)
	if not pad:
		for e in events:
			if e is InputEventKey:
				return e
		return null
	var prefer_stick := action in ["move_left", "move_right", "down", "ui_up", "ui_down"]
	var button: InputEvent = null
	var motion: InputEvent = null
	for e in events:
		if e is InputEventJoypadButton and button == null:
			button = e
		elif e is InputEventJoypadMotion and motion == null:
			motion = e
	if prefer_stick and motion:
		return motion
	return button if button else motion


func set_event(ev: InputEvent) -> void:
	if ev is InputEventKey:
		kind = Kind.KEY
		var kc: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
		var s := OS.get_keycode_string(kc)
		if ARROWS.has(s):
			dir = ARROWS[s]
			s = ""
		text = KEY_NAMES.get(s, s)
	elif ev is InputEventJoypadButton:
		match ev.button_index:
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y:
				kind = Kind.FACE
				text = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"}[ev.button_index]
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				kind = Kind.SHOULDER
				text = "LB" if ev.button_index == JOY_BUTTON_LEFT_SHOULDER else "RB"
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
				kind = Kind.DPAD
				dir = {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN,
						JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}[ev.button_index]
			JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK:
				kind = Kind.STICK
				text = "L" if ev.button_index == JOY_BUTTON_LEFT_STICK else "R"
			JOY_BUTTON_START:
				kind = Kind.SYSTEM
				text = "Start"
			JOY_BUTTON_BACK:
				kind = Kind.SYSTEM
				text = "Back"
			_:
				kind = Kind.FACE
				text = str(ev.button_index)
	elif ev is InputEventJoypadMotion:
		match ev.axis:
			JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
				kind = Kind.SHOULDER
				text = "LT" if ev.axis == JOY_AXIS_TRIGGER_LEFT else "RT"
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				kind = Kind.STICK
				text = "L" if ev.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] else "R"
				var sgn := signf(ev.axis_value)
				dir = Vector2(sgn, 0) if ev.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X] else Vector2(0, sgn)


func _font() -> Font:
	return get_theme_default_font() if is_inside_tree() else measure_font()


## Boyut hesabı için yazı tipi (sahneye girmeden önce): proje temasındaki yazı tipi
static func measure_font() -> Font:
	var t := ThemeDB.get_project_theme()
	if t and t.default_font:
		return t.default_font
	var d := ThemeDB.get_default_theme()
	return d.default_font if d and d.default_font else ThemeDB.fallback_font


func _font_size() -> int:
	return int(h * 0.64)


func _fit() -> void:
	var w := h
	match kind:
		Kind.KEY:
			if text != "":
				w = maxf(h, measure_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x + 18.0)
		Kind.SHOULDER, Kind.SYSTEM:
			w = maxf(h * 1.4, measure_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x + 16.0)
	custom_minimum_size = Vector2(w + 3.0, h + 4.0)  # gölge payı
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var w := size.x - 3.0
	var sd := hash(text) + int(kind) * 31 + int(dir.x * 3 + dir.y * 7)
	var lw := maxf(2.0, h * 0.08)
	var shadow := Vector2(1.5, 2.5)
	match kind:
		Kind.KEY, Kind.SHOULDER, Kind.SYSTEM:
			var r := Rect2(lw, lw, w - lw * 2.0, h - lw * 2.0)
			var pts := Doodle.box_points(r, h * 0.26, 0.5, sd, 12.0)
			var sh := pts.duplicate()
			for i in sh.size():
				sh[i] += shadow
			Doodle.fill(self, sh, Color(Doodle.INK, 0.4))
			Doodle.fill(self, pts, Doodle.PAPER if kind == Kind.KEY else Doodle.PAPER_DARK)
			Doodle.stroke(self, Doodle.stroke_loop(pts, 2, Vector2(1.0, -0.8)), Doodle.INK, lw)
			if dir != Vector2.ZERO:
				_triangle(Vector2(w / 2.0, h / 2.0), dir, h * 0.2, Doodle.INK)
			else:
				_text_center(Rect2(0, -1, w, h), text, Doodle.INK)
		Kind.FACE:
			var mid := Vector2(w / 2.0, h / 2.0)
			var rad := h / 2.0 - lw
			var ring := Doodle.circle_points(mid, Vector2.ONE * rad, 0.5, sd, 22)
			var poly := Doodle.circle_poly(mid, Vector2.ONE * rad, 0.5, sd, 22)
			var sh := poly.duplicate()
			for i in sh.size():
				sh[i] += shadow
			Doodle.fill(self, sh, Color(Doodle.INK, 0.4))
			Doodle.fill(self, poly, FACE_COLORS.get(text, Doodle.PAPER_DARK))
			Doodle.stroke(self, ring, Doodle.INK, lw)
			_text_center(Rect2(0, -1, w, h), text, Doodle.INK)
		Kind.STICK:
			var mid := Vector2(w / 2.0, h / 2.0)
			var rad := h / 2.0 - lw
			var ring := Doodle.circle_points(mid, Vector2.ONE * rad, 0.5, sd, 22)
			var poly := Doodle.circle_poly(mid, Vector2.ONE * rad, 0.5, sd, 22)
			var sh := poly.duplicate()
			for i in sh.size():
				sh[i] += shadow
			Doodle.fill(self, sh, Color(Doodle.INK, 0.4))
			Doodle.fill(self, poly, Doodle.PAPER_DARK)
			Doodle.stroke(self, ring, Doodle.INK, lw)
			if both_ways:
				_triangle(mid + Vector2(-h * 0.2, 0), Vector2.LEFT, h * 0.15, Doodle.INK)
				_triangle(mid + Vector2(h * 0.2, 0), Vector2.RIGHT, h * 0.15, Doodle.INK)
			elif dir != Vector2.ZERO:
				_triangle(mid + dir * h * 0.06, dir, h * 0.2, Doodle.INK)
			else:
				_text_center(Rect2(0, -1, w, h), text, Doodle.INK)
		Kind.DPAD:
			var mid := Vector2(w / 2.0, h / 2.0)
			var a := h * 0.5 - lw
			var t := h * 0.17
			var cross := PackedVector2Array([
				mid + Vector2(-t, -a), mid + Vector2(t, -a), mid + Vector2(t, -t), mid + Vector2(a, -t),
				mid + Vector2(a, t), mid + Vector2(t, t), mid + Vector2(t, a), mid + Vector2(-t, a),
				mid + Vector2(-t, t), mid + Vector2(-a, t), mid + Vector2(-a, -t), mid + Vector2(-t, -t)])
			var sh := cross.duplicate()
			for i in sh.size():
				sh[i] += shadow
			Doodle.fill(self, sh, Color(Doodle.INK, 0.4))
			Doodle.fill(self, cross, Doodle.PAPER_DARK)
			if dir != Vector2.ZERO:
				var arm := Rect2(mid.x - t, mid.y - t, t * 2, t * 2)
				arm.position += dir * (a - t)
				Doodle.fill(self, Doodle.box_points(arm, 1.0, 0.0, 1), Doodle.SUN)
			var closed := cross.duplicate()
			closed.append(cross[0])
			Doodle.stroke(self, closed, Doodle.INK, lw)


func _triangle(center: Vector2, d: Vector2, s: float, c: Color) -> void:
	var side := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([center + d * s, center - d * s + side * s, center - d * s - side * s]), c)


func _text_center(r: Rect2, s: String, c: Color) -> void:
	if s == "":
		return
	var f := _font()
	var fs := _font_size()
	var ts := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := Vector2(r.position.x + (r.size.x - ts.x) / 2.0,
			r.position.y + (r.size.y + f.get_ascent(fs) - f.get_descent(fs)) / 2.0)
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
