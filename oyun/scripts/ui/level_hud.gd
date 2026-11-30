class_name LevelHud
extends CanvasLayer
## Level arayüzü: level başlığı, aktif questler (not kâğıdı), bildirimler, ışık sayacı, zamanlayıcı
## ve ortada büyük mesaj (ör. Gate'e varınca). Diyalog açıkken quest listesi gizlenir (çakışmasın).
## Tuş ipuçları burada değil: ihtiyaç anında alt ortada belirirler (bkz. TutorialHints).

var quests: QuestLog
var player: Player

var _root: Control
var _title: Label
var _subtitle: Label
var _title_line: Control
var _tracker: PanelContainer
var _tracker_list: VBoxContainer
var _light_box: PanelContainer
var _light: Label
var _toast_box: PanelContainer
var _toast_label: Label
var _timer: Label
var _center: Label
var _toasts: Array[String] = []
var _toast_busy := false


func _ready() -> void:
	layer = 4
	_root = Squiggle.mount(self, 1.4)

	# --- Başlık (level açılışında) ---
	_title = UiKit.chalk("", 70, Doodle.PAPER, 13)
	_anchor_top_center(_title, 100, 760)
	_title_line = Control.new()
	_title_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_line.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title_line.offset_left = -190
	_title_line.offset_right = 190
	_title_line.offset_top = 188
	_title_line.offset_bottom = 214
	_title_line.pivot_offset = Vector2(190, 13)
	_title_line.draw.connect(func() -> void:
		Doodle.stroke(_title_line, Doodle.squiggle(Vector2(4, 13), Vector2(376, 13), 4.5, 28.0), Doodle.SUN, 6.0))
	_root.add_child(_title_line)
	_subtitle = UiKit.chalk("", 30, UiKit.CHALK, 9)
	_anchor_top_center(_subtitle, 218, 760)
	for c: CanvasItem in [_title, _title_line, _subtitle]:
		c.modulate.a = 0.0

	# --- Işık sayacı (sağ üst) ---
	_light_box = PanelContainer.new()
	_light_box.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 8.0, Vector2(3, 4), 12.0, 3.0, UiKit.INK, 1.2))
	_light_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_light_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_light_box.offset_top = 14
	_light_box.offset_right = -20
	_light_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_light_box)
	var lh := HBoxContainer.new()
	lh.add_theme_constant_override("separation", 6)
	_light_box.add_child(lh)
	lh.add_child(UiKit.icon("orb", 34.0, Doodle.SUN_LIGHT))
	_light = UiKit.label("", 26, UiKit.INK)
	_light.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lh.add_child(_light)
	_light_box.hide()

	# --- Quest listesi: not kâğıdı (sağ üst, sayacın altında) ---
	_tracker = PanelContainer.new()
	_tracker.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 14.0, Vector2(5, 6), 10.0, 3.0, UiKit.INK, 1.6))
	_tracker.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tracker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tracker.offset_top = 76
	_tracker.offset_right = -22
	_tracker.custom_minimum_size.x = 330
	_tracker.rotation = 0.012
	_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_tracker)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	_tracker.add_child(tv)
	tv.add_child(UiKit.label("Quests", 22, UiKit.CORAL))
	_tracker_list = VBoxContainer.new()
	_tracker_list.add_theme_constant_override("separation", 8)
	tv.add_child(_tracker_list)
	_tracker.hide()

	# --- Bildirim (üst orta) ---
	_toast_box = PanelContainer.new()
	_toast_box.add_theme_stylebox_override("panel", UiKit.box(Doodle.MINT.lightened(0.35), 10.0, Vector2(4, 5), 12.0, 3.0, UiKit.INK, 1.4))
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_box.offset_top = 22
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast_box)
	_toast_label = UiKit.label("", 26, UiKit.INK)
	_toast_box.add_child(_toast_label)
	_toast_box.hide()

	_timer = UiKit.chalk("", 58, Doodle.SUN_LIGHT, 11)
	_anchor_top_center(_timer, 84, 300)
	_timer.hide()

	# --- Ortada büyük mesaj ---
	_center = UiKit.chalk("", 54, Doodle.PAPER, 11)
	_center.set_anchors_preset(Control.PRESET_CENTER)
	_center.offset_left = -560.0
	_center.offset_right = 560.0
	_center.offset_top = -140.0
	_center.offset_bottom = 140.0
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_center)
	_center.hide()


func bind(q: QuestLog) -> void:
	quests = q
	quests.changed.connect(_refresh_tracker)
	quests.notify.connect(toast)
	_refresh_tracker()


func set_player(p: Player) -> void:
	player = p


func _anchor_top_center(l: Label, top: float, width: float) -> void:
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.offset_left = -width / 2.0
	l.offset_right = width / 2.0
	l.offset_top = top
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(l)


func _process(_delta: float) -> void:
	# Diyalog/QTE açıkken quest listesi ve bildirim diyalog kutusuyla çakışmasın
	var busy := DialogueBox.ui_busy(get_tree())
	_tracker.visible = not busy and _tracker_list.get_child_count() > 0
	if busy:
		_toast_box.hide()


## Level başlığını birkaç saniye göster
func show_title(title: String, subtitle := "") -> void:
	_title.text = title
	_subtitle.text = subtitle
	var tw := create_tween()
	for c: CanvasItem in [_title, _title_line, _subtitle]:
		c.modulate.a = 0.0
		tw.parallel().tween_property(c, "modulate:a", 1.0, 0.6)
	_title_line.scale.x = 0.0
	tw.parallel().tween_property(_title_line, "scale:x", 1.0, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	for c: CanvasItem in [_title, _title_line, _subtitle]:
		tw.parallel().tween_property(c, "modulate:a", 0.0, 0.8)


func set_light(got: float, total: float) -> void:
	_light_box.visible = total > 0.0
	_light.text = "%d / %d" % [got, total]


func set_timer(seconds: float) -> void:
	_timer.visible = seconds > 0.0
	_timer.text = "%.1f" % seconds


## Ortada büyük mesaj (boş metin gizler)
func show_center(text: String) -> void:
	_center.text = text
	_center.visible = text != ""


## Kısa bildirim; art arda gelenler sıraya girer
func toast(text: String) -> void:
	_toasts.append(text)
	if not _toast_busy:
		_next_toast()


func _next_toast() -> void:
	if _toasts.is_empty() or not is_inside_tree():
		_toast_busy = false
		_toast_box.hide()
		return
	_toast_busy = true
	_toast_label.text = _toasts.pop_front()
	_toast_box.modulate.a = 1.0
	_toast_box.visible = not DialogueBox.ui_busy(get_tree())
	# Genişlik metne göre değişti: ortala
	_toast_box.reset_size()
	_toast_box.offset_left = -_toast_box.size.x / 2.0
	_toast_box.offset_right = _toast_box.size.x / 2.0
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(_toast_box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_next_toast)


func _refresh_tracker() -> void:
	if quests == null:
		return
	for c in _tracker_list.get_children():
		_tracker_list.remove_child(c)
		c.queue_free()
	for q: Dictionary in quests.active_list():
		var e := VBoxContainer.new()
		e.add_theme_constant_override("separation", 0)
		var prog := "  %d/%d" % [q["count"], q["total"]] if q["total"] > 0 else ""
		e.add_child(UiKit.label(q["title"] + prog, 24, UiKit.INK))
		if q["objective"] != "":
			var o := UiKit.label(q["objective"], 20, UiKit.MUTED)
			o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o.custom_minimum_size.x = 300
			e.add_child(o)
		_tracker_list.add_child(e)
	_tracker.visible = _tracker_list.get_child_count() > 0 and not DialogueBox.ui_busy(get_tree())
	_tracker.reset_size()
