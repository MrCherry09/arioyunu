extends SceneTree
## Menü testleri: ana menü, duraklatma (pause), ayarlar; kol/klavye ile gezinme ve ayarların etkisi.
## Çalıştırma (oyun/ klasöründen):
##   godot --headless --path . -s res://tests/menu_test.gd
## Hepsi geçerse çıkış kodu 0, biri bile kalırsa 1.

var _pass := 0
var _fail := 0
var _fails: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(name: String, cond: bool, info: Variant = "") -> void:
	if cond:
		_pass += 1
		print("  OK    ", name)
	else:
		_fail += 1
		_fails.append(name)
		print("  FAIL  ", name, "   -> ", info)


func frames(n: int) -> void:
	for i in n:
		await process_frame


## Gerçek bir tuş olayı gönder (menüler _unhandled_input / odak sistemiyle çalışır)
func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(3)


func pad(button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(3)


func _wait_scene(path: String) -> void:
	for i in 600:
		if current_scene and current_scene.scene_file_path == path:
			break
		await process_frame
	await frames(5)


func focused() -> Control:
	return root.gui_get_focus_owner()


func _abilities_menu() -> AbilitiesMenu:
	for n in current_scene.find_children("*", "Control", true, false):
		if n is AbilitiesMenu and not n.is_queued_for_deletion():
			return n
	return null


func _skill_nodes(am: Control) -> Array:
	return am.find_children("Node_*", "Control", true, false).filter(func(n: Node) -> bool: return n is SkillNode)


func _find_button(n: Node, text: String) -> Button:
	for b: Button in n.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func _glyphs(n: Node) -> Array:
	return n.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is InputGlyph)


func _pause_menu() -> Control:
	for n in current_scene.find_children("*", "Control", true, false):
		if n.has_method("pause") and n.has_method("resume"):
			return n
	return null


func _run() -> void:
	root.get_node("GameManager").save_path = "user://test_savegame.json"
	root.get_node("GameManager").delete_save()
	var settings := root.get_node_or_null("SettingsManager")
	var old_shake: Variant = settings.get_setting("screenshake") if settings else null

	print("== Ana menü")
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await frames(10)
	var title_ok := current_scene.find_children("*", "Label", true, false) \
			.any(func(l: Label) -> bool: return l.text.replace(char(10), " ") == "From the Heavens")
	check("başlık 'From the Heavens'", title_ok)
	var play_btn: Button = current_scene.find_children("*", "Button", true, false)[0]
	check("giriş ekranı: düğmeler görünmez, odak yok", play_btn.get_parent().modulate.a == 0.0 and focused() == null)
	await key(KEY_SPACE)  # herhangi bir tuş menüyü açar
	await frames(3)
	check("tuşa basınca menü açıldı", not current_scene.get("_intro") and focused() == play_btn)
	var f := focused()
	check("açılışta ilk düğme (Play) seçili", f is Button and f.text == "Play", f)

	var labels := current_scene.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	check("ana menüde yetenekler düğmesi yok", not labels.any(func(t: String) -> bool: return "Abilities" in t), labels)
	check("kayıt yokken Continue yok", not "Continue" in labels, labels)

	# Ayarlara gir ve geri dön (klavye)
	await key(KEY_DOWN)
	check("aşağı ok ile Settings seçildi", focused() is Button and focused().text == "Settings", focused())
	await key(KEY_ENTER)
	await frames(3)
	check("ayarlar açılınca ilk ayar (ses) seçili", focused() is HSlider, focused())
	var back: Button = current_scene.find_children("*", "Button", true, false) \
			.filter(func(b: Button) -> bool: return b.text == "Back")[0]
	back.pressed.emit()
	await frames(3)
	check("ayarlardan dönünce Settings düğmesi seçili", focused() is Button and focused().text == "Settings", focused())

	# Ayarlarda B: geri
	await key(KEY_ENTER)
	await frames(3)
	await pad(JOY_BUTTON_B)
	await frames(2)
	check("ayarlarda kolda B: ana menüye döndü", focused() is Button and focused().text == "Settings", focused())

	# Kol ile oyuna başla: yukarı çık, A'ya bas
	await pad(JOY_BUTTON_DPAD_UP)
	if focused() is Button and focused().text == "Continue":
		await pad(JOY_BUTTON_DPAD_UP)
	check("kol D-pad ile Play seçildi", focused() is Button and focused().text == "Play", focused())
	await pad(JOY_BUTTON_A)
	await _wait_scene("res://scenes/levels/level_1_forest.tscn")
	check("kol A ile oyun başladı (yükleme -> Level 1)", current_scene != null \
			and current_scene.scene_file_path == "res://scenes/levels/level_1_forest.tscn", current_scene)

	print("== Duraklatma")
	var m := current_scene
	await frames(10)
	m.dialogue.stop()
	var pm := _pause_menu()
	check("pause menüsü sahnede", pm != null)
	await key(KEY_ESCAPE)
	check("Esc: oyun durdu, menü açık", paused and pm.visible)
	check("pause açılınca Resume seçili", focused() is Button and focused().text == "Resume", focused())
	await key(KEY_ESCAPE)
	check("tekrar Esc: oyun devam", not paused and not pm.visible)
	await pad(JOY_BUTTON_START)
	check("kolda Start: oyun durdu", paused and pm.visible)

	# Yetenekler ekranı (oyun içinden): kilitli/açık durum ve klavye + kol tuşları
	await key(KEY_DOWN)
	check("pause: aşağı ok ile Abilities & Skills", focused() is Button and focused().text == "Abilities & Skills",
			focused())
	await key(KEY_ENTER)
	await frames(3)
	var am2 := _abilities_menu()
	check("pause > yetenekler açıldı, oyun hâlâ duraklı", am2 != null and paused)
	if am2:
		var nodes := _skill_nodes(am2)
		check("yetenekler: 4 tüy + 7 temel hareket düğümü", nodes.size() == 11, nodes.size())
		check("yetenekler: ilk düğüm (çift zıplama) seçili", focused() is SkillNode and focused().id == "double_jump", focused())
		var locked := nodes.filter(func(n: SkillNode) -> bool: return n.locked).map(func(n: SkillNode) -> String: return n.id)
		check("Level 1 başında 4 tüy yeteneği kilitli", locked.size() == 4
				and Abilities.UNLOCKABLE.all(func(id: String) -> bool: return id in locked), locked)
		am2.find_child("Node_jump", true, false).grab_focus()
		await frames(3)
		var g := _glyphs(am2)
		check("zıplama: klavyede Space", g.any(func(x: InputGlyph) -> bool:
				return x.kind == InputGlyph.Kind.KEY and x.text == "Space"), g.map(func(x: InputGlyph) -> String: return x.text))
		check("zıplama: kolda A", g.any(func(x: InputGlyph) -> bool:
				return x.kind == InputGlyph.Kind.FACE and x.text == "A"))
		am2.find_child("Node_dash", true, false).grab_focus()
		await frames(3)
		var dash_g := _glyphs(am2)
		check("dash (kilitli): klavyede Shift, kolda X", dash_g.any(func(x: InputGlyph) -> bool: return x.text == "Shift")
				and dash_g.any(func(x: InputGlyph) -> bool: return x.kind == InputGlyph.Kind.FACE and x.text == "X"))
		check("kilitli tüy: açıklama (bir tüy seni bekliyor)", "waits" in am2._desc.text, am2._desc.text)
		am2.find_child("Node_move", true, false).grab_focus()
		await frames(3)
		var move_g := _glyphs(am2)
		check("yürüme: kolda tek çubuk glifi", move_g.any(func(x: InputGlyph) -> bool: return x.both_ways))
		var first := focused()
		await pad(JOY_BUTTON_DPAD_RIGHT)
		check("kol D-pad ile düğümler arasında gezinme", focused() != first and focused() is SkillNode, focused())
	await pad(JOY_BUTTON_B)
	await frames(2)
	check("kolda B: yeteneklerden pause menüsüne (oyun duraklı)", _abilities_menu() == null and paused and pm.visible
			and focused() is Button and focused().text == "Abilities & Skills", focused())
	check("kayıt yokken 'Load Checkpoint' gizli", not _find_button(pm, "Load Checkpoint").visible)

	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await frames(3)
	check("pause > Settings açıldı, ses ayarı seçili", focused() is HSlider, focused())
	var back2: Button = m.find_children("*", "Button", true, false) \
			.filter(func(b: Button) -> bool: return b.text == "Back")[0]
	back2.pressed.emit()
	await frames(3)
	check("pause ayarlarından dönünce Settings seçili", focused() is Button and focused().text == "Settings", focused())
	pm.resume()
	await frames(3)
	check("Resume ile oyun devam", not paused)

	print("== Oyun içi HUD ve ayarlar (test odaları, gizli debug yoluyla)")
	root.get_node("GameFlow").load_scene("res://scenes/test_rooms.tscn", "Test rooms")
	await _wait_scene("res://scenes/test_rooms.tscn")
	m = current_scene
	await frames(10)
	m._dialogue.stop()
	var feather_room := -1
	for i in m._rooms.size():
		if m._rooms[i]["title"] == "Collect the Feathers":
			feather_room = i
	m._go_to_room(0)
	await frames(5)
	check("tüy sayacı tüysüz odada gizli", not m._feather_label.visible)
	m._go_to_room(feather_room)
	await frames(5)
	check("tüy sayacı tüy odasında görünüyor", m._feather_label.visible)
	m._dialogue.stop()

	# Sarsıntı kapalıyken ışık topu kamerayı sarsmaz
	if settings:
		settings.set_setting("screenshake", false)
		var orb_room := -1
		for i in m._rooms.size():
			if m._rooms[i]["title"] == "Light Orbs":
				orb_room = i
		m._go_to_room(orb_room)
		await frames(10)
		var p: Node2D = m.get_node("Player")
		var cam: Camera2D = root.get_viewport().get_camera_2d()
		p.global_position = Vector2(orb_room * m.STRIDE + 300, 590)
		p.reset_physics_interpolation()
		var moved := false
		for i in 90:
			await process_frame
			if cam.offset != Vector2.ZERO:
				moved = true
		check("Screen Shake kapalı: kamera sarsılmadı", not moved)
		settings.set_setting("screenshake", true)
		m._go_to_room(orb_room)
		await frames(10)
		# Toplanan toplar geri gelmez: hâlâ duran bir topa git
		var orbs := root.get_tree().get_nodes_in_group("light_orbs").filter(
				func(o: Node) -> bool: return not o._taken)
		p.global_position = (orbs[0] as Node2D).global_position
		p.reset_physics_interpolation()
		moved = false
		for i in 90:
			await process_frame
			if cam.offset != Vector2.ZERO:
				moved = true
		check("Screen Shake açık: kamera sarsıldı", moved)
		settings.set_setting("screenshake", old_shake)

	print("== Ana menüye dönüş")
	_pause_menu().pause()
	await frames(2)
	_pause_menu()._on_main_menu()
	await frames(10)
	check("pause > Main Menu: ana menüye dönüldü, oyun duraklı değil",
			current_scene.scene_file_path == "res://scenes/ui/main_menu.tscn" and not paused, current_scene)

	print("\nSONUÇ: %d geçti, %d kaldı" % [_pass, _fail])
	for x in _fails:
		print("  kalan: ", x)
	quit(0 if _fail == 0 else 1)
