extends Control
## MainMenu — Oyunun açılış ekranı: gece göğü, elle çizilmiş yıldızlar, başlık ve düğmeler.
##   • Continue   → (kayıt varsa) son kontrol noktasından devam eder
##   • Play       → yeni oyun (kayıt varsa "New Game"; eski kayıt ilk kontrol noktasında üstüne yazılır)
##   • Settings   → OptionsMenu
##   • Quit
## Yetenekler ekranı burada yok: oyun içinden (duraklatma menüsü) açılır.
## Alt ekranlarda B / Esc geri döner.

const OptionsMenu := preload("res://scripts/ui/options_menu.gd")

var _host: Control
var _front: Control
var _btn_container: VBoxContainer
var _sub: Control = null
var _sub_button: Button = null
var _feather: DoodleIcon
var _hint: HBoxContainer
var _settings_btn: Button
var _t := 0.0


func _ready() -> void:
	get_tree().paused = false
	GameInput.setup()  # menüde de kol tuşları tanımlı olsun (A: onay, B: geri)
	_build_ui()
	UiKit.on_device_changed(self, _on_device_changed)
	# Kol/klavye ile gezinebilmek için ilk düğme seçili başlasın
	_btn_container.get_child(0).grab_focus.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	if _feather:
		_feather.position.y = sin(_t * 1.8) * 5.0
		_feather.rotation = sin(_t * 1.1) * 0.08


# ── UI Oluşturucu ────────────────────────────────────────────────────

func _build_ui() -> void:
	add_child(SkyBackdrop.new())   # arka plan titremez: Squiggle grubunun dışında
	_host = Squiggle.mount(self, 2.0)

	_front = UiKit.fill(Control.new())
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(_front)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.add_child(UiKit.fill(center))
	center.offset_bottom = -34  # biraz yukarıda dursun (altta çizimler var)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	# Başlığın üstünde süzülen tüy
	var feather_box := Control.new()
	feather_box.custom_minimum_size = Vector2(0, 92)
	feather_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(feather_box)
	_feather = UiKit.icon("feather", 84.0, Doodle.SUN_LIGHT)
	_feather.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_feather.offset_left = -42
	_feather.offset_right = 42
	_feather.pivot_offset = Vector2(42, 42)
	feather_box.add_child(_feather)

	var title := UiKit.chalk("From the Heavens", 84, Doodle.PAPER, 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var underline := Control.new()
	underline.custom_minimum_size = Vector2(0, 26)
	underline.draw.connect(func() -> void:
		var w := underline.size.x
		Doodle.stroke(underline, Doodle.squiggle(Vector2(w * 0.2, 12), Vector2(w * 0.8, 12), 4.0, 26.0), Doodle.SUN, 5.0))
	vbox.add_child(underline)
	var tagline := UiKit.chalk("a fairy tale about a fallen light", 26, UiKit.CHALK, 8)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(tagline)
	vbox.add_child(UiKit.spacer(26))

	_btn_container = VBoxContainer.new()
	_btn_container.add_theme_constant_override("separation", 14)
	_btn_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_btn_container)

	var info := _save_info()
	if not info.is_empty():
		_add_button("Continue", _on_continue)
	_add_button("New Game" if not info.is_empty() else "Play", _on_play)
	_settings_btn = _add_button("Settings", _on_settings)
	_add_button("Quit", _on_quit)

	if not info.is_empty():
		var s := UiKit.chalk("Saved: %s" % info.get("summary", ""), 20, UiKit.CHALK_DIM, 6)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(UiKit.spacer(10))
		vbox.add_child(s)

	# ── Alt bilgi: sürüm (sol) ve gezinme ipucu (sağ) ──
	var version_label := UiKit.chalk("v0.1  ·  Godot 4.7", 17, UiKit.CHALK_DIM, 5)
	version_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version_label.offset_left = 18
	version_label.offset_top = -36
	_front.add_child(version_label)

	_hint = HBoxContainer.new()
	_hint.add_theme_constant_override("separation", 8)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -18
	_hint.offset_bottom = -14
	_front.add_child(_hint)
	_fill_hint()


func _save_info() -> Dictionary:
	var gm := get_node_or_null("/root/GameManager")
	return gm.save_info() if gm and gm.has_method("save_info") else {}


func _fill_hint() -> void:
	for c in _hint.get_children():
		_hint.remove_child(c)
		c.queue_free()
	var pad := UiKit.using_pad(self)
	for item: Array in [[[["ui_up"], ["ui_down"]], "Choose"], [[["ui_accept"]], "Select"]]:
		_hint.add_child(UiKit.controls(item[0], pad, 28.0))
		var l := UiKit.chalk(item[1], 20, UiKit.CHALK, 6)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hint.add_child(l)
		_hint.add_child(UiKit.spacer(0, 10))


func _on_device_changed(_pad: bool) -> void:
	_fill_hint()


func _add_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(340, 58)
	btn.add_theme_font_size_override("font_size", 28)
	btn.pressed.connect(callback)
	_btn_container.add_child(btn)
	return btn


# ── Düğme İşleyicileri ───────────────────────────────────────────────

func _on_play() -> void:
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").start_game()
	else:
		get_tree().change_scene_to_file("res://scenes/levels/level_1_forest.tscn")


func _on_continue() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("continue_game"):
		flow.continue_game()


func _open_sub(sub: Control, from: Button) -> void:
	if _sub != null:
		return
	_front.hide()
	_sub = sub
	_sub_button = from
	sub.back_pressed.connect(_on_sub_back)
	_host.add_child(sub)


func _on_settings() -> void:
	_open_sub(OptionsMenu.new(), _settings_btn)


func _on_sub_back() -> void:
	if _sub:
		_sub.queue_free()
		_sub = null
	_front.show()
	if _sub_button:
		_sub_button.grab_focus.call_deferred()


func _on_quit() -> void:
	get_tree().quit()
