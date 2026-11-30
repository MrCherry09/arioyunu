class_name AbilitiesMenu
extends Control
## Yetenekler ve tuşlar ekranı: bir defter sayfası. Solda meleğin dört tüyü, yukarı tırmanan çizili bir yolun
## üstünde (bulunanlar sarı tüy, bulunmayanlar kilitli); altında herkesin yaptığı hareketler.
## Sağ sayfada seçili hareket: ne işe yaradığı, onu oynayan küçük bir animasyon ve klavye + kol tuşları.
## Kol / klavye ile düğümler arasında gezilir (yön tuşları / D-pad), fareyle üstüne gelinir; B / Esc geri döner.
## Açık/kilitli durumu oyuncudan (yoksa bu oturumdaki tüylerden) okunur.

signal back_pressed

const MAP_SIZE := Vector2(600, 500)
## Tüylerin haritadaki yerleri (merkez): aşağıdan yukarı tırmanan yol
const FEATHER_POS := {
	"double_jump": Vector2(92, 246),
	"glide": Vector2(240, 150),
	"dash": Vector2(388, 238),
	"updraft": Vector2(505, 106),
}
## Küçük düğmelerde kısa adlar
const SHORT := {"wall_jump": "Wall Jump", "pound": "Pound", "drop": "Drop", "interact": "Talk", "slide": "Slide"}
const BASICS: Array[String] = ["move", "jump", "wall_jump", "slide", "pound", "drop", "interact"]

var _have: Dictionary = {}
var _map: Control
var _nodes := {}
var _kicker: Label
var _title: Label
var _desc: Label
var _diagram: MoveDiagram
var _kb_box: VBoxContainer
var _pad_box: VBoxContainer
var _back: Button
var _hint_row: HBoxContainer
var _selected := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiKit.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_have = unlocked()
	_build()
	UiKit.on_device_changed(self, _on_device_changed)
	_nodes["double_jump"].grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		back_pressed.emit()
		get_viewport().set_input_as_handled()


## Açık yetenekler: sahnede oyuncu varsa onunkiler, yoksa bu oturumdaki tüyler
func unlocked() -> Dictionary:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p:
		return p.abilities
	var d := {}
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		for id: String in flow.abilities:
			d[id] = true
	return d


func _is_locked(id: String) -> bool:
	return Abilities.is_unlockable(id) and not _have.has(id)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(Doodle.NIGHT_TOP, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.fill(dim))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.fill(center))
	var page := PanelContainer.new()
	page.custom_minimum_size = Vector2(1080, 560)   # sabit: hangi yetenek seçilirse seçilsin pencere aynı boyutta kalır
	page.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 18.0, Vector2(8, 9), 20.0, 3.8, UiKit.INK, 2.0))
	center.add_child(page)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	page.add_child(cols)

	# --- Sol sayfa: harita ---
	_map = Control.new()
	_map.custom_minimum_size = MAP_SIZE
	_map.draw.connect(_draw_map)
	cols.add_child(_map)
	var got := 0
	for id: String in Abilities.UNLOCKABLE:
		if _have.has(id):
			got += 1
	var head := UiKit.label("The Angel's Feathers", 34, UiKit.INK)
	head.position = Vector2(4, 0)
	_map.add_child(head)
	var count := UiKit.label("%d of %d found" % [got, Abilities.UNLOCKABLE.size()], 22, UiKit.CORAL)
	count.position = Vector2(6, 40)
	_map.add_child(count)
	for id: String in Abilities.UNLOCKABLE:
		var a := Abilities.info(id)
		var n := SkillNode.new().setup(id, a["name"], 44.0, _is_locked(id), true, a.get("part", 0))
		n.position = FEATHER_POS[id] - Vector2(n.size.x / 2.0, 44.0 + 14.0)
		n.selected.connect(_show)
		_map.add_child(n)
		_nodes[id] = n
	var basics_head := UiKit.label("Everyone can do these", 24, UiKit.CORAL)
	basics_head.position = Vector2(4, 338)
	_map.add_child(basics_head)
	for i in BASICS.size():
		var id := BASICS[i]
		var a := Abilities.info(id)
		var n := SkillNode.new().setup(id, SHORT.get(id, a["name"]), 24.0, false, false)
		n.position = Vector2(6.0 + i * 84.0, 366.0)
		n.selected.connect(_show)
		_map.add_child(n)
		_nodes[id] = n

	# --- Sağ sayfa: ayrıntı ---
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(420, 524)
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)
	_kicker = _fixed_label(UiKit.label("", 22, UiKit.CORAL), 30)
	right.add_child(_kicker)
	_title = _fixed_label(UiKit.label("", 44, UiKit.INK), 60)
	right.add_child(_title)
	var sq := Control.new()
	sq.custom_minimum_size = Vector2(0, 16)
	sq.draw.connect(func() -> void:
		Doodle.stroke(sq, Doodle.squiggle(Vector2(2, 8), Vector2(sq.size.x * 0.55, 8), 3.0, 20.0), UiKit.SUN, 4.5))
	right.add_child(sq)
	_desc = UiKit.label("", 24, UiKit.MUTED)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.max_lines_visible = 2
	_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_desc.custom_minimum_size = Vector2(412, 72)
	_desc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(_desc)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(412, 146)
	frame.add_theme_stylebox_override("panel", UiKit.box(Doodle.PAPER_DARK, 8.0, Vector2(3, 4), 12.0, 2.8, UiKit.INK, 1.4))
	right.add_child(frame)
	_diagram = MoveDiagram.new()
	_diagram.pad = UiKit.using_pad(self)
	frame.add_child(_diagram)
	right.add_child(UiKit.spacer(2))
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	right.add_child(cards)
	_kb_box = _card(cards, "Keyboard")
	_pad_box = _card(cards, "Controller")
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(foot)
	_back = Button.new()
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(150, 46)
	_back.add_theme_font_size_override("font_size", 24)
	_back.pressed.connect(func() -> void: back_pressed.emit())
	foot.add_child(_back)
	_hint_row = HBoxContainer.new()
	_hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(_hint_row)
	_fill_hint()


## Tek satırlık etiket: uzun metin kutuyu genişletmesin, yüksekliği sabit
func _fixed_label(l: Label, h: float) -> Label:
	l.custom_minimum_size = Vector2(412, h)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## Tuş kartı: genişlik ve yükseklik sabit (içerik ne olursa olsun), içerik taşarsa kırpılır
func _card(parent: Control, caption: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(200, 100)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.clip_contents = true
	pc.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 10.0, Vector2(3, 4), 10.0, 2.6, UiKit.INK, 1.2))
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	pc.add_child(v)
	v.add_child(UiKit.label(caption, 20, UiKit.CORAL))
	var inner := VBoxContainer.new()
	inner.custom_minimum_size = Vector2(0, 42)
	inner.add_theme_constant_override("separation", 1)
	v.add_child(inner)
	return inner


func _fill_hint() -> void:
	for c in _hint_row.get_children():
		_hint_row.remove_child(c)
		c.queue_free()
	_hint_row.add_child(UiKit.controls([["abilities"], ["ui_cancel"]], UiKit.using_pad(self), 30.0))
	var l := UiKit.label("Close", 22, UiKit.MUTED)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_row.add_child(l)


func _on_device_changed(_pad: bool) -> void:
	_fill_hint()
	if _diagram:
		_diagram.pad = UiKit.using_pad(self)


## Seçili düğümün bilgilerini sağ sayfaya yaz
func _show(id: String) -> void:
	_selected = id
	var a := Abilities.info(id)
	var locked := _is_locked(id)
	var feather := Abilities.is_unlockable(id)
	_kicker.text = ("Feather from Part %d" % a.get("part", 1)) if feather else "Everyone can do this"
	if feather:
		_kicker.text += " - locked" if locked else " - found"
	_title.text = a.get("name", id)
	_desc.text = ("A feather waits for you in Part %d, on the main path." % a.get("part", 1)) \
			if locked else a.get("desc", "")
	_diagram.move = id
	_diagram.dim = locked
	for pair in [[_kb_box, false], [_pad_box, true]]:
		var box: VBoxContainer = pair[0]
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
		var row := UiKit.controls(a.get("keys", []), pair[1], 34.0)
		row.modulate.a = 0.55 if locked else 1.0
		box.add_child(row)


# --- Harita çizimi: tüyleri birbirine bağlayan yol ---

func _draw_map() -> void:
	var order: Array[String] = Abilities.UNLOCKABLE
	var start := Vector2(20, 318)
	var prev := start
	# Başlangıç işareti (alt solda küçük ayak izi noktaları)
	for i in 3:
		Doodle.fill(_map, Doodle.circle_points(start + Vector2(i * 16.0, -i * 14.0), Vector2.ONE * 4.0, 0.3, i, 8, 1.0), Color(Doodle.INK, 0.4))
	prev = start + Vector2(34, -38)
	for id in order:
		var to: Vector2 = FEATHER_POS[id]
		var found := _have.has(id)
		var dir := (to - prev).normalized()
		var a := prev + dir * 6.0
		var b := to - dir * 56.0
		var pts := Doodle.squiggle(a, b, 4.0, 34.0)
		if found:
			Doodle.stroke(_map, pts, Color(Doodle.INK, 0.8), 3.4)
		else:
			var i := 0
			while i + 3 < pts.size():
				Doodle.stroke(_map, pts.slice(i, i + 3), Color(Doodle.INK, 0.3), 3.0)
				i += 5
		prev = to + dir * 50.0
	# Yolun sonunda küçük bir kapı parıltısı
	var g: Vector2 = FEATHER_POS["updraft"] + Vector2(70, -62)
	Doodle.fill(_map, Doodle.star_points(g, 14.0, 4.0, 4, 0.0, 0.3, 3), Color(Doodle.SUN, 0.9))
	Doodle.fill(_map, Doodle.star_points(g + Vector2(-20, 16), 7.0, 2.0, 4, 0.0, 0.2, 4), Color(Doodle.SUN, 0.7))
	# Alt bölümü ayıran dalgalı çizgi
	Doodle.stroke(_map, Doodle.squiggle(Vector2(4, 332), Vector2(MAP_SIZE.x - 10, 332), 2.5, 30.0), Color(Doodle.INK, 0.25), 2.8)
