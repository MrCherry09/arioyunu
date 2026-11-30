extends Control
## PauseMenu — Oyun içi duraklama menüsü (Esc / kolda Start). Bir defter sayfası gibi:
## solda bulunulan level ve aktif questler, sağda düğmeler.
##   • Resume                → oyuna dön
##   • Abilities & Skills    → tüyler (açık / kilitli) ve tuşlar
##   • Load Checkpoint       → (kayıt varsa) son kontrol noktasına dön
##   • Settings / Main Menu / Quit
## Alt ekranlarda B / Esc bir geri döner; Start (ve üst seviyede B / Esc) oyuna döner.
## PROCESS_MODE_ALWAYS: duraklatılmışken de çalışır.

const OptionsMenu := preload("res://scripts/ui/options_menu.gd")

var _host: Control
var _btn_container: VBoxContainer
var _sub: Control = null          ## Açık alt ekran (ayarlar / yetenekler)
var _sub_button: Button = null    ## Alt ekran kapanınca odak dönecek düğme
var _overlay: ColorRect
var _panel: PanelContainer
var _resume_btn: Button
var _abilities_btn: Button
var _load_btn: Button
var _settings_btn: Button
var _place: Label
var _quest_box: VBoxContainer
var _ab_glyph: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameInput.setup()  # "pause" ve menü tuşları (kolda Start, A, B) tanımlı olsun
	UiKit.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_host = Squiggle.mount(self, 1.7)
	_build_ui()


## Yetenekler kısayolu (Tab / Back): oyundan doğrudan yetenekler ekranını aç, tekrar basınca kapat.
## _input: Tab normalde odak gezintisi olarak yenir, ona kalmadan yakala. Sadece level'larda (test odalarında yok).
func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("abilities") or event.is_echo():
		return
	if get_tree().get_first_node_in_group("level") == null:
		return
	if not visible and DialogueBox.ui_busy(get_tree()):
		return
	get_viewport().set_input_as_handled()
	if not visible:
		pause()
		_on_abilities()
	elif _sub is AbilitiesMenu:
		resume()
	elif _sub == null:
		_on_abilities()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			resume()
		else:
			pause()
		get_viewport().set_input_as_handled()
	elif visible and _sub == null and event.is_action_pressed("ui_cancel"):
		resume()
		get_viewport().set_input_as_handled()


# ── Aç / Kapat ───────────────────────────────────────────────────────

## Oyunu duraklatıp menüyü gösterir.
func pause() -> void:
	_close_sub()
	_refresh_info()
	visible = true
	get_tree().paused = true
	Sfx.play("pause_in")
	_resume_btn.grab_focus.call_deferred()  # kol/klavye ile gezinme


## Menüyü kapatıp oyuna devam eder.
func resume() -> void:
	_close_sub()
	visible = false
	get_tree().paused = false
	Sfx.play("pause_out")


# ── UI Oluşturucu ────────────────────────────────────────────────────

func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(Doodle.NIGHT_TOP, 0.78)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_host.add_child(UiKit.fill(_overlay))

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(UiKit.fill(center))

	_panel = PanelContainer.new()
	center.add_child(_panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 26)
	_panel.add_child(cols)

	# Sol sayfa: nerede olduğun ve questler
	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(350, 360)
	info.add_theme_constant_override("separation", 6)
	cols.add_child(info)
	info.add_child(UiKit.label("Paused", 22, UiKit.CORAL))
	_place = UiKit.label("", 38, UiKit.INK)
	_place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_place)
	var sq := Control.new()
	sq.custom_minimum_size = Vector2(0, 20)
	sq.draw.connect(func() -> void:
		Doodle.stroke(sq, Doodle.squiggle(Vector2(2, 10), Vector2(sq.size.x * 0.7, 10), 3.0, 20.0), UiKit.SUN, 4.5))
	info.add_child(sq)
	info.add_child(UiKit.label("Quests", 24, UiKit.CORAL))
	_quest_box = VBoxContainer.new()
	_quest_box.add_theme_constant_override("separation", 10)
	info.add_child(_quest_box)

	# Ortadaki kesikli sayfa çizgisi
	var line := Control.new()
	line.custom_minimum_size = Vector2(10, 0)
	line.draw.connect(func() -> void:
		var x := line.size.x / 2.0
		var y := 4.0
		while y < line.size.y - 8.0:
			Doodle.stroke(line, PackedVector2Array([Vector2(x, y), Vector2(x + 0.5, y + 12.0)]), Color(UiKit.INK, 0.4), 3.0)
			y += 22.0)
	cols.add_child(line)

	# Sağ sayfa: düğmeler
	_btn_container = VBoxContainer.new()
	_btn_container.add_theme_constant_override("separation", 12)
	_btn_container.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.add_child(_btn_container)
	_resume_btn = _add_button("Resume", resume)
	_abilities_btn = _add_button("Abilities & Skills", _on_abilities)
	_ab_glyph = Control.new()
	_ab_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_abilities_btn.add_child(_ab_glyph)
	_fill_ab_glyph()
	UiKit.on_device_changed(self, func(_pad: bool) -> void: _fill_ab_glyph())
	_load_btn = _add_button("Load Checkpoint", _on_load)
	_settings_btn = _add_button("Settings", _on_settings)
	_add_button("Main Menu", _on_main_menu)
	_add_button("Quit", _on_quit)


## "Abilities & Skills" düğmesinin sağında kısayol tuşu (klavye / kol)
func _fill_ab_glyph() -> void:
	for c in _ab_glyph.get_children():
		_ab_glyph.remove_child(c)
		c.queue_free()
	var g := InputGlyph.for_action("abilities", UiKit.using_pad(self), 28.0)
	_ab_glyph.add_child(g)
	_ab_glyph.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_ab_glyph.position = Vector2(300.0 - g.custom_minimum_size.x - 12.0, (52.0 - g.custom_minimum_size.y) / 2.0)


func _add_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(300, 52)
	btn.add_theme_font_size_override("font_size", 26)
	btn.pressed.connect(callback)
	_btn_container.add_child(btn)
	return btn


## Bulunulan level ve aktif questler
func _refresh_info() -> void:
	for c in _quest_box.get_children():
		_quest_box.remove_child(c)
		c.queue_free()
	var gm := get_node_or_null("/root/GameManager")
	_load_btn.visible = gm != null and gm.has_method("has_save") and gm.has_save()
	var lv := get_tree().get_first_node_in_group("level")
	if lv == null:
		_place.text = "Test rooms"
		_quest_box.add_child(UiKit.label("No quests here.", 21, UiKit.MUTED))
		return
	_place.text = lv.level_title
	var list: Array = lv.quests.active_list() if lv.quests else []
	if list.is_empty():
		_quest_box.add_child(UiKit.label("No active quests.", 21, UiKit.MUTED))
	for q: Dictionary in list:
		var prog := "  %d/%d" % [q["count"], q["total"]] if q["total"] > 0 else ""
		_quest_box.add_child(UiKit.label(q["title"] + prog, 24, UiKit.INK))
		if q["objective"] != "":
			var o := UiKit.label(q["objective"], 20, UiKit.MUTED)
			o.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			o.custom_minimum_size.x = 340
			_quest_box.add_child(o)


# ── Alt ekranlar ─────────────────────────────────────────────────────

func _open_sub(sub: Control, from: Button) -> void:
	if _sub != null:
		return
	_panel.hide()
	_sub = sub
	_sub_button = from
	sub.back_pressed.connect(_on_sub_back)
	_host.add_child(sub)


func _on_abilities() -> void:
	_open_sub(AbilitiesMenu.new(), _abilities_btn)
	# "Yetenekler" kısayol ipucu görevini yaptı
	var lv := get_tree().get_first_node_in_group("level")
	if lv and lv.get("hints") != null:
		lv.hints.complete("abilities")


func _on_settings() -> void:
	_open_sub(OptionsMenu.new(), _settings_btn)


func _on_sub_back() -> void:
	var b := _sub_button
	_close_sub()
	if b:
		b.grab_focus.call_deferred()


func _close_sub() -> void:
	if _sub:
		_sub.queue_free()
		_sub = null
	if _panel:
		_panel.show()


func _on_load() -> void:
	resume()
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("continue_game"):
		flow.continue_game()


func _on_main_menu() -> void:
	resume()   # Unpause first
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").go_to_main_menu()
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_quit() -> void:
	get_tree().quit()
