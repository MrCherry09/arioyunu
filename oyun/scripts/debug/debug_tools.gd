extends CanvasLayer
## DebugTools (autoload): oyun içi hata ayıklama paneli ve kısayolları — levellerde hızlı gezinmek için.
## Sadece hata ayıklama sürümlerinde (editörden çalıştırınca) açıktır; yayın sürümünde Ctrl+Shift+F1 ile açılır.
##
## Kısayollar (panel kapalıyken de çalışır):
##   F1             paneli aç / kapat
##   PageDown / ]   rotadaki sonraki noktaya ışınlan (Route/P00, P01... bkz. docs/level-duzenleme.md)
##   PageUp / [     önceki noktaya ışınlan
##   F2             uçma (duvarlardan geçer; Shift/dash: hızlı)        F3   ölümsüzlük
##   F4             tüm yetenekleri aç                                  F9   level'ı bitir
##   Ctrl+Shift+1/2/3  level'a atla (kayıt kapanır), N: level'ı bitir, T: test odaları (bkz. GameFlow)
## Hata ayıklama atlaması yapılınca oturumun geri kalanında kayıt yazılmaz (gerçek kayıt bozulmasın).

var enabled := false
var _panel: PanelContainer
var _info: Label
var _badge: Label
var _point_label: Label
var _route_i := -1
var _god: CheckBox
var _noclip: CheckBox
var _feather_boxes := {}
var _story_btns := {}
var _speed_label: Label
var _scale_slider: HSlider
var _status: Label
var _cp_i := -1


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	enabled = OS.is_debug_build()
	_build()
	_panel.hide()


func _level() -> Node:
	return get_tree().get_first_node_in_group("level")


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _flow() -> Node:
	return get_node_or_null("/root/GameFlow")


# =====================================================================
# Girdi
# =====================================================================

func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.physical_keycode == KEY_F1 and k.ctrl_pressed and k.shift_pressed:
		enabled = not enabled
		if not enabled:
			_panel.hide()
		get_viewport().set_input_as_handled()
		return
	if not enabled:
		return
	match k.physical_keycode:
		KEY_F1:
			_panel.visible = not _panel.visible
		KEY_PAGEDOWN, KEY_BRACKETRIGHT:
			step_route(1)
		KEY_PAGEUP, KEY_BRACKETLEFT:
			step_route(-1)
		KEY_F2:
			set_noclip(not _noclip.button_pressed)
		KEY_F3:
			set_god(not _god.button_pressed)
		KEY_F4:
			unlock_all()
		KEY_F9:
			finish_level()
		_:
			return
	get_viewport().set_input_as_handled()


# =====================================================================
# İşlevler (panel düğmeleri ve kısayollar bunları çağırır)
# =====================================================================

func route_points() -> Array:
	var lv := _level()
	var r := lv.get_node_or_null("Route") if lv else null
	return r.get_children() if r else []


func teleport(pos: Vector2) -> void:
	var p := _player()
	if p == null:
		return
	var lv := _level()
	# Level 1 açılışında bariyer/karşılaşma ışınlanmayı engellemesin: melek yanımıza gelir
	if lv and lv.has_method("skip_intro") and not lv.get("_met_angel"):
		lv.skip_intro()
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	p.set_spawn(pos)
	if lv and lv.get("cam") != null:
		lv.cam.reset_smoothing()
	if lv and lv.get("angel") != null and lv.angel.visible:
		lv.angel.snap_to_player()


## Rotadaki sonraki / önceki noktaya ışınlan (en yakın noktadan başlayarak)
func step_route(dir: int) -> void:
	var pts := route_points()
	var p := _player()
	if pts.is_empty() or p == null:
		_say("No route in this scene")
		return
	if _route_i < 0 or _route_i >= pts.size() or p.global_position.distance_to((pts[_route_i] as Node2D).global_position) > 400.0:
		var best := 0
		for i in pts.size():
			if p.global_position.distance_to((pts[i] as Node2D).global_position) \
					< p.global_position.distance_to((pts[best] as Node2D).global_position):
				best = i
		_route_i = best
	_route_i = clampi(_route_i + dir, 0, pts.size() - 1)
	var m := pts[_route_i] as Node2D
	teleport(m.global_position)
	_say("Route %s  (%d / %d)" % [m.name, _route_i + 1, pts.size()])


func step_checkpoint() -> void:
	var cps := get_tree().get_nodes_in_group("checkpoints")
	if cps.is_empty():
		_say("No checkpoints here")
		return
	_cp_i = (_cp_i + 1) % cps.size()
	var cp := cps[_cp_i] as Node2D
	teleport(cp.global_position + Vector2(0, -25))
	_say("Checkpoint %s" % cp.name)


func set_god(on: bool) -> void:
	var p := _player()
	if p:
		p.god = on
	_god.set_pressed_no_signal(on)
	_update_badge()


func set_noclip(on: bool) -> void:
	var p := _player()
	if p:
		p.noclip = on
		if not on:
			p.velocity = Vector2.ZERO
	_noclip.set_pressed_no_signal(on)
	_update_badge()


func set_ability(id: String, on: bool) -> void:
	var p := _player()
	var flow := _flow()
	if p == null:
		return
	var list: Array = p.abilities.keys()
	if on and id not in list:
		list.append(id)
	elif not on:
		list.erase(id)
	p.set_abilities(list)
	if flow:
		flow.abilities = list.duplicate()
	_sync_feathers()


func unlock_all() -> void:
	var p := _player()
	if p == null:
		return
	p.set_abilities(Abilities.UNLOCKABLE)
	var flow := _flow()
	if flow:
		flow.abilities = Abilities.UNLOCKABLE.duplicate()
	_sync_feathers()
	_say("All abilities unlocked")


func set_story(key: String, value: String) -> void:
	var flow := _flow()
	if flow:
		flow.story[key] = value
	_sync_story()


func finish_level() -> void:
	var lv := _level()
	if lv and lv.has_method("complete"):
		lv.complete()


func go_level(n: int) -> void:
	var flow := _flow()
	if flow:
		get_tree().paused = false
		flow.goto_level(n, true)


func restart_level() -> void:
	var flow := _flow()
	var lv := _level()
	if flow and lv:
		get_tree().paused = false
		flow.goto_level(lv.level_index, true)


func give(item: String, n: int) -> void:
	var p := _player()
	if p:
		p.items[item] = int(p.items.get(item, 0)) + n
		_say("+%d %s" % [n, item])


func skip_intro() -> void:
	var lv := _level()
	if lv and lv.has_method("skip_intro"):
		lv.skip_intro()
		_say("Intro skipped")


func save_now() -> void:
	var flow := _flow()
	var lv := _level()
	if flow and lv:
		var was: bool = flow.saving_enabled
		flow.saving_enabled = true
		var ok: bool = flow.save_checkpoint(lv, "")
		flow.saving_enabled = was
		_say("Saved" if ok else "Save failed")


func load_save() -> void:
	var flow := _flow()
	if flow and flow.continue_game():
		get_tree().paused = false
	else:
		_say("No save to load")


func delete_save() -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		gm.delete_save()
		_say("Save deleted")


## Sonu doğrudan oynat (rozet verilmez: sadece sahneyi denemek için)
func play_ending(id: String) -> void:
	var flow := _flow()
	if flow:
		flow.saving_enabled = false
		get_tree().paused = false
		flow.play_ending(id, false)


## Tüm rozetleri aç / sil (gerçek profili değiştirir; ana menüde görünür)
func unlock_badges(all: bool) -> void:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null:
		return
	if all:
		for id: String in StoryData.ENDING_ORDER:
			gm.unlock_ending(id)
		gm.profile["again"] = false   # "yine mi sen?" cümlesi bir sonraki oyunu bozmasın
		gm.save_profile()
	else:
		gm.reset_profile()
	_say("All badges unlocked" if all else "Badges cleared")


func set_time_scale(v: float) -> void:
	Engine.time_scale = v
	_speed_label.text = "Speed x%.2f" % v


# =====================================================================
# Panel
# =====================================================================

func _say(text: String) -> void:
	_status.text = text
	var lv := _level()
	if lv and lv.get("hud") != null:
		lv.hud.toast(text)


func _update_badge() -> void:
	var parts := []
	if _god.button_pressed:
		parts.append("GOD")
	if _noclip.button_pressed:
		parts.append("NOCLIP")
	if Engine.time_scale != 1.0:
		parts.append("x%.2f" % Engine.time_scale)
	_badge.text = "  ".join(parts)
	_badge.visible = not parts.is_empty()


func _build() -> void:
	_badge = UiKit.chalk("", 26, UiKit.CORAL, 7)
	_badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_badge.offset_left = 16
	_badge.offset_top = -44
	_badge.hide()
	add_child(_badge)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.PAPER, 0.96), 12.0, Vector2(4, 5), 12.0, 3.0))
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.offset_left = 10
	_panel.offset_top = 10
	add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 596)   # görüntü alanı 648 px: panel sığsın, taşan kısım kayar
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	scroll.add_child(v)

	v.add_child(UiKit.label("Debug  (F1 hides)", 24, UiKit.CORAL))
	_info = UiKit.label("", 17, UiKit.MUTED)
	v.add_child(_info)
	_status = UiKit.label("", 18, UiKit.INK)
	v.add_child(_status)

	v.add_child(_title("Move around"))
	var r1 := _row(v)
	_btn(r1, "< Prev  (PgUp)", func() -> void: step_route(-1))
	_btn(r1, "Next >  (PgDn)", func() -> void: step_route(1))
	var r2 := _row(v)
	_btn(r2, "Checkpoint", step_checkpoint)
	_btn(r2, "To exit", func() -> void:
		var lv := _level()
		var e: Node = lv.ent("Exit") if lv and lv.has_method("ent") else null
		if e == null and lv:
			e = lv.ent("Gate")
		if e:
			teleport((e as Node2D).global_position + (e.get("size") if e.get("size") != null else Vector2.ZERO) / 2.0))
	_btn(r2, "Spawn", func() -> void:
		var lv := _level()
		if lv and lv.has_node("Spawn"):
			teleport(lv.get_node("Spawn").global_position))

	v.add_child(_title("Levels (saving off afterwards)"))
	var r3 := _row(v)
	for i in 3:
		_btn(r3, "Part %d" % (i + 1), go_level.bind(i + 1))
	_btn(r3, "Restart", restart_level)
	var r3b := _row(v)
	_btn(r3b, "Finish level (F9)", finish_level)
	_btn(r3b, "Skip intro", skip_intro)

	v.add_child(_title("Player"))
	var r4 := _row(v)
	_god = _check(r4, "God (F3)", set_god)
	_noclip = _check(r4, "Fly (F2)", set_noclip)
	var r5 := _row(v)
	for id: String in Abilities.UNLOCKABLE:
		var cb := _check(r5, Abilities.display_name(id).replace("Ride the ", ""), func(on: bool) -> void: set_ability(id, on))
		_feather_boxes[id] = cb
	var r6 := _row(v)
	_btn(r6, "All abilities (F4)", unlock_all)
	_btn(r6, "No abilities", func() -> void:
		var p := _player()
		if p:
			p.set_abilities([])
			var flow := _flow()
			if flow:
				flow.abilities = []
			_sync_feathers())
	var r7 := _row(v)
	_btn(r7, "+ Rope", give.bind("rope", 1))
	_btn(r7, "+3 Wood", give.bind("wood", 3))

	v.add_child(_title("Story choices"))
	var r8 := _row(v)
	for key in ["child", "climber", "spirit"]:
		var b := _btn(r8, key + ": -", func() -> void:
			var flow := _flow()
			var cur: String = flow.story.get(key, "") if flow else ""
			var order := ["", "helped", "skipped"]
			set_story(key, order[(order.find(cur) + 1) % 3]))
		_story_btns[key] = b

	v.add_child(_title("Time and saves"))
	_speed_label = UiKit.label("Speed x1.00", 18, UiKit.INK)
	v.add_child(_speed_label)
	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.25
	_scale_slider.max_value = 3.0
	_scale_slider.step = 0.25
	_scale_slider.value = 1.0
	_scale_slider.custom_minimum_size = Vector2(300, 24)
	_scale_slider.value_changed.connect(func(x: float) -> void:
		set_time_scale(x)
		_update_badge())
	v.add_child(_scale_slider)
	var r9 := _row(v)
	_btn(r9, "Save now", save_now)
	_btn(r9, "Load save", load_save)
	_btn(r9, "Delete save", delete_save)

	v.add_child(_title("Endings (no badge given)"))
	var r10 := _row(v)
	for id: String in StoryData.ENDING_ORDER:
		_btn(r10, StoryData.ENDINGS[id]["name"], play_ending.bind(id))
	var r11 := _row(v)
	_btn(r11, "Unlock all badges", unlock_badges.bind(true))
	_btn(r11, "Clear badges", unlock_badges.bind(false))


func _title(text: String) -> Label:
	var l := UiKit.label(text, 19, UiKit.CORAL)
	return l


func _row(parent: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	parent.add_child(h)
	return h


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	for s in ["normal", "hover", "pressed"]:
		var fill := UiKit.PAPER if s == "normal" else (UiKit.SUN_LIGHT if s == "hover" else Color("f6a592"))
		b.add_theme_stylebox_override(s, UiKit.box(fill, 7.0, Vector2(2, 3), 8.0, 2.4, UiKit.INK, 0.8))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _check(parent: Control, text: String, cb: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 17)
	c.toggled.connect(cb)
	parent.add_child(c)
	return c


func _sync_feathers() -> void:
	var p := _player()
	for id: String in _feather_boxes:
		(_feather_boxes[id] as CheckBox).set_pressed_no_signal(p != null and p.abilities.has(id))


func _sync_story() -> void:
	var flow := _flow()
	for key: String in _story_btns:
		var cur: String = flow.story.get(key, "") if flow else ""
		(_story_btns[key] as Button).text = "%s: %s" % [key, cur if cur != "" else "-"]


func _process(_delta: float) -> void:
	if not enabled or not _panel.visible:
		return
	var p := _player()
	var lv := _level()
	var t := "Level: %s" % (lv.level_title if lv else "(none)")
	if p:
		var tile := (p.global_position + Vector2(0, 25)) / 48.0
		t += "\nTile (%.1f, %.1f)   vel (%d, %d)\nfloor %s   FPS %d" % [tile.x, tile.y, p.velocity.x, p.velocity.y,
				str(p.is_on_floor()), Engine.get_frames_per_second()]
	_info.text = t
	_sync_feathers()
	_sync_story()
