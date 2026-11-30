extends SceneTree
## Yeni özellik testleri:
##   intro    : düşen melek, ışık sütunu, bariyer, yaklaşınca otomatik karşılaşma
##   tutorial : tuş ipuçları (alt orta kart, tik, bir kez), HintZone, yeni yetenek ipucu
##   save     : kontrol noktasında kaydet, Continue / Load Checkpoint ile devam, bozuk kayıt, debug atlamada kayıt yok
##   debug    : DebugTools (ışınlanma, ölümsüzlük, uçma, yetenek, level atlama, hız)
##   style    : Squiggle + doodle tema, "Squiggly UI" ayarı
##   endings  : üç son (seçimlere göre), bitiş kartı, kalıcı rozetler, ana menüde rozetler, debug araçları
##              (-- endings_full: tam oynanış, dakikalar sürer, varsayılan çalıştırmaya dahil değildir)
##   sprites  : insan şablonları sağa bakar (kod çevirmeleri buna güvenir), meleğin ten rengi
##   art      : sahne arka planları ve kapı (piksel-art PNG'ler: boyutlar, ara sahneler, 3. level kapısı)
##   effects  : yetenek efektleri (halka, parçacık, afterimage, smear, kanat, ışık sütunu, rüzgar shader'ı)
## Çalıştırma (oyun/ klasöründen):
##   godot --headless --path . -s res://tests/features_test.gd            (hepsi)
##   godot --headless --path . -s res://tests/features_test.gd -- save    (sadece kayıt)
## Hepsi geçerse çıkış kodu 0, biri bile kalırsa 1.

const TILE := 48.0
const LEVELS := [
	"res://scenes/levels/level_1_forest.tscn",
	"res://scenes/levels/level_2_mountain.tscn",
	"res://scenes/levels/level_3_clouds.tscn",
]
const SAVE := "user://test_savegame.json"

var _pass := 0
var _fail := 0
var _fails: Array[String] = []
var lv: Node
var p: Player
var flow: Node
var gm: Node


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
		await physics_frame


## Girdi cihazını kola çevir (A basılı kalmasın diye bırakılır; yoksa sonraki zıplama/onay basışları algılanmaz)
func switch_to_pad() -> void:
	var jp := InputEventJoypadButton.new()
	jp.device = 0
	jp.button_index = JOY_BUTTON_A
	jp.pressed = true
	Input.parse_input_event(jp)
	await frames(3)
	jp = jp.duplicate()
	jp.pressed = false
	Input.parse_input_event(jp)
	await frames(3)


## Girdi cihazını klavyeye döndür (basılı tuş kalmasın diye bırakılır)
func switch_to_keyboard() -> void:
	await key(KEY_F12)


func release_all() -> void:
	for a in ["move_left", "move_right", "jump", "down", "dash", "interact"]:
		Input.action_release(a)


func tap(action: String, n := 2) -> void:
	Input.action_press(action)
	await frames(n)
	Input.action_release(action)
	await frames(2)


func key(code: Key, ctrl := false, shift := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.ctrl_pressed = ctrl
	e.shift_pressed = shift
	e.pressed = true
	Input.parse_input_event(e)
	await frames(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await frames(2)


func _run() -> void:
	flow = root.get_node("GameFlow")
	gm = root.get_node("GameManager")
	gm.save_path = SAVE
	gm.delete_save()
	var only: Array = OS.get_cmdline_user_args()
	var all := only.is_empty()
	if all or "intro" in only:
		print("== Açılış: melek, ışık sütunu, bariyer, otomatik karşılaşma")
		await _test_intro()
	if all or "tutorial" in only:
		print("== Eğitim ipuçları")
		await _test_tutorial()
	if all or "save" in only:
		print("== Kaydet / yükle")
		await _test_save()
	if all or "debug" in only:
		print("== Hata ayıklama araçları")
		await _test_debug()
	if all or "style" in only:
		print("== Squiggle ve doodle tema")
		await _test_style()
	if all or "dialogue" in only:
		print("== Diyalog seçenekleri")
		await _test_dialogue()
	if all or "abilities" in only:
		print("== Yetenekler ekranı: kısayol, ipucu, sabit boyut")
		await _test_abilities_ui()
	if all or "world" in only:
		print("== Dünya: paralaks, ağaç evleri, bulut rafları, sadeleştirme")
		await _test_world()
	if all or "sprites" in only:
		print("== Sprite yönü ve renk")
		_test_sprites()
	if all or "art" in only:
		print("== Sahne resimleri ve kapı")
		await _test_art()
	if all or "effects" in only:
		print("== Yetenek efektleri")
		await _test_effects()
	if all or "endings" in only:
		print("== Sonlar ve rozetler")
		await _test_endings()
	if "endings_full" in only:
		print("== Sonlar: tam oynanış")
		await _test_endings_full()
	release_all()
	Engine.time_scale = 1.0
	gm.delete_save()
	gm.reset_profile()
	print("\nSONUÇ: %d geçti, %d kaldı" % [_pass, _fail])
	for f in _fails:
		print("  kalan: ", f)
	quit(0 if _fail == 0 else 1)


# =====================================================================
# Yardımcılar
# =====================================================================

## Level'ı temiz oturumla aç. skip_intro: Level 1 açılışını atla
func open_level(path: String, skip_intro := true, abilities: Array = []) -> void:
	flow.abilities = abilities.duplicate()
	flow.tutorial_done = {}
	flow.story = {}
	flow.resume = {}
	flow.saving_enabled = true
	flow.current_level = LEVELS.find(path) + 1   # normal akıştan açılmış gibi (doğrudan çalıştırma kayıt yazmaz)
	change_scene_to_file(path)
	await _level_ready(path)
	if skip_intro and lv.has_method("skip_intro"):
		lv.skip_intro()
	elif lv.has_method("skip_intro"):
		# Açılış sürüyor: düşen melek belirsin
		for i in 600:
			if lv.get("_fallen") != null and is_instance_valid(lv.get("_fallen")):
				break
			await frames(1)
	await frames(5)


## Sahne yüklendi ve level hazır (oyuncu kilidi kalktı, açılış sahnesi bitti)
func _level_ready(path: String) -> void:
	for i in 900:
		if current_scene and current_scene.scene_file_path == path and current_scene.get("player") != null:
			break
		await process_frame
	lv = current_scene
	p = lv.player
	await frames(20)   # level _start() çalışsın (açılış sahnesi girdiyi kilitler)
	for i in 500:
		if not p.input_locked:
			break
		await frames(1)
	await frames(5)


func put_at(pos: Vector2) -> void:
	for i in 60:
		if not p.input_locked and not lv.dialogue.active:
			break
		await frames(1)
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await frames(6)


func feet(tx: float, ty: float) -> Vector2:
	return Vector2(tx * TILE, ty * TILE - 25.0)


func glyphs_in(n: Node) -> Array:
	return n.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is InputGlyph)


func choose(i: int) -> void:
	for k in i:
		await tap("move_right")
	await tap("interact")
	await frames(3)


func finish_dialogue() -> void:
	var d: DialogueBox = lv.dialogue
	var g := 0
	while d.active and g < 80:
		if d._asking() and d._opts.visible:
			for k in d._choices.size() - 1:
				await tap("move_right")
		await tap("interact")
		g += 1
	await frames(15)


# =====================================================================
# Açılış
# =====================================================================

func _test_intro() -> void:
	await open_level(LEVELS[0], false)
	var site: Vector2 = lv.ent("CrashSite").position
	check("açılış: düşen melek NPC'si sahnede", lv._fallen != null and is_instance_valid(lv._fallen))
	check("açılış: ışık sütunu (god rays) var", lv._beacon != null and is_instance_valid(lv._beacon))
	var mat: ShaderMaterial = lv._beacon._sprite.material
	check("ışık sütunu: pixelated_god_rays gölgelendiricisi", mat != null and mat.shader.resource_path.ends_with("pixelated_god_rays.gdshader"))
	check("ışık sütunu: gürültü dokusu bağlı", mat.get_shader_parameter("noiseTex") != null)
	check("açılış: meleğe kadar bariyer var", p.x_max < INF and p.x_max > site.x, p.x_max)
	await frames(10)
	check("açılış: melek ekran dışındayken kenarda ok", lv._beacon._pointer.visible)
	check("açılış: 'move' ipucu geldi", lv.hints.current == "move", lv.hints.current)

	# Bariyer: karşılaşma devre dışıyken (ör. başka bir şey meşgul) meleğin ötesine geçilemez
	lv._meeting = true
	await put_at(Vector2(site.x - 3 * TILE, site.y - 25))
	Input.action_press("move_right")
	await frames(120)
	Input.action_release("move_right")
	check("bariyer: melekten çok öteye geçilemiyor", p.global_position.x <= site.x + lv.BARRIER_PAST + 2.0, p.global_position.x - site.x)
	check("bariyer: melekten önce de durmuyor (ötesine kadar yürüdü)", p.global_position.x > site.x)

	# Otomatik karşılaşma: yeterince yaklaşınca oyuncu kilitlenir, meleğe yürür, konuşma başlar
	lv._meeting = false
	await put_at(Vector2(site.x - 5 * TILE, site.y - 25))
	await frames(6)
	check("karşılaşma: yaklaşınca girdi kilitlendi", p.input_locked)
	check("karşılaşma: 'move' ipucu geri çekildi (ya da tik çiziyor)", lv.hints.current != "move" or lv.hints.finished)
	for i in 400:
		if lv.dialogue.active:
			break
		await frames(1)
	check("karşılaşma: konuşma kendiliğinden başladı", lv.dialogue.active)
	check("karşılaşma: oyuncu meleğe yürüdü", absf(p.global_position.x - (site.x - 100.0)) < 30.0, p.global_position.x - site.x)
	check("karşılaşma: melek NPC'sinin konuşması (ANGEL)", lv.dialogue._speaker == "ANGEL", lv.dialogue._speaker)
	for i in 400:
		if lv.dialogue.active and lv.dialogue._asking() and lv.dialogue._opts.visible:
			break
		await frames(1)
		if lv.dialogue.active and not lv.dialogue._asking():
			await tap("interact", 2)
	await choose(2)   # "I'll help you."
	await finish_dialogue()
	check("karşılaşma sonrası: melek yanımızda", lv._met_angel and lv.angel.visible and lv.angel.player == p)
	check("karşılaşma sonrası: bariyer kalktı", p.x_max == INF)
	check("karşılaşma sonrası: oyuncu serbest", not p.input_locked)
	check("karşılaşma sonrası: melek NPC'si kalktı", not is_instance_valid(lv._fallen) or lv._fallen.is_queued_for_deletion())
	await frames(110)
	check("karşılaşma sonrası: ışık sütunu söndü", not is_instance_valid(lv._beacon))
	check("karşılaşma sonrası: otomatik kayıt", gm.has_save() and int(gm.game_data["level"]) == 1)


# =====================================================================
# Eğitim ipuçları
# =====================================================================

func _test_tutorial() -> void:
	await open_level(LEVELS[0])
	var h: TutorialHints = lv.hints
	check("ipucu: başta yok", h.current == "")
	var z: Node2D = lv.ent("HintJump")
	check("ipucu bölgesi sahnede (HintJump: jump)", z != null and z.hint == "jump")
	var on_ground := Vector2(z.size.x / 2.0, z.size.y - 25.0)
	await put_at(z.global_position + on_ground)
	await frames(8)
	check("ipucu: bölgeye girince 'jump' geldi", h.current == "jump", h.current)
	check("ipucu: kart alt ortada görünür", h._card.visible and h._card.modulate.a > 0.0)
	var vp := lv.get_viewport().get_visible_rect().size
	var cc := h._card.global_position + h._card.size / 2.0
	check("ipucu: kart ekranın alt ortasında", absf(cc.x - vp.x / 2.0) < 80.0 and cc.y > vp.y * 0.65, cc)
	var g := glyphs_in(h._card)
	check("ipucu: klavye tuşu Space çizili", g.any(func(x: InputGlyph) -> bool: return x.kind == InputGlyph.Kind.KEY and x.text == "Space"))
	# Tuş cihazı kola dönünce glif de değişir
	await switch_to_pad()
	g = glyphs_in(h._card)
	check("ipucu: kola geçince A düğmesi çizili", g.any(func(x: InputGlyph) -> bool: return x.kind == InputGlyph.Kind.FACE and x.text == "A"))
	await switch_to_keyboard()
	# Zıplayınca tik çizilir ve kart kaybolur
	await tap("jump", 3)
	await frames(4)
	check("ipucu: zıplayınca tamamlandı (tik)", h.finished and h.is_done("jump"), [h.finished, h._done_map()])
	await frames(5)
	check("ipucu: tik ilerledi", h._tick.progress > 0.0)
	await frames(140)
	check("ipucu: kısa süre sonra kayboldu", h.current == "" and not h._card.visible, h.current)
	# Bir daha gösterilmez
	await put_at(z.global_position + Vector2(-600, z.size.y - 25.0))
	await put_at(z.global_position + on_ground)
	await frames(8)
	check("ipucu: yapılan ipucu bir daha gelmiyor", h.current == "", h.current)

	# Yapmadan çıkarsa geri çekilir, yeniden girince tekrar gelir
	flow.tutorial_done = {}
	await put_at(z.global_position + Vector2(-600, z.size.y - 25.0))
	await put_at(z.global_position + on_ground)
	await frames(8)
	check("ipucu: yapılmamışsa yeniden girince tekrar geldi", h.current == "jump")
	await put_at(z.global_position + Vector2(-600, z.size.y - 25.0))
	await frames(40)
	check("ipucu: bölgeden çıkınca çekildi, yapılmış sayılmadı", h.current == "" and not h.is_done("jump"), h.current)

	# 'move': yürüyünce tamam
	h.request("move")
	await frames(3)
	check("ipucu: move istendi", h.current == "move")
	Input.action_press("move_right")
	await frames(60)
	Input.action_release("move_right")
	await frames(5)
	check("ipucu: yürüyünce 'move' tamamlandı", h.is_done("move"))

	# Kilitli yetenek için ipucu verilmez
	await frames(150)
	h.request("dash")
	await frames(3)
	check("ipucu: kilitli yetenek (dash) için gösterilmiyor", h.current != "dash", h.current)
	p.unlock(Abilities.DASH)
	h.request("dash")
	await frames(3)
	check("ipucu: açılınca dash gösteriliyor", h.current == "dash", h.current)
	await tap("dash", 2)
	await frames(6)
	check("ipucu: dash yapılınca tamamlandı", h.is_done("dash"))

	# Konuşma sırasında kart gizlenir; konuşma başlayınca 'interact' tamamlanır
	await frames(150)
	# (Dash sırasında oyuncu HintJump bölgesine girmiş olabilir: onu çek)
	if h.current != "":
		h.dismiss(h.current)
		await frames(10)
	h.request("interact")
	await frames(3)
	check("ipucu: interact istendi", h.current == "interact", [h.current, h.finished, h._queue])
	lv.dialogue.play([["ANGEL", "..."]])
	await frames(6)
	check("ipucu: konuşma açılınca 'interact' tamamlandı", h.is_done("interact"), h._done_map())
	check("ipucu: konuşma sırasında kart gizli", not h._card.visible or h.finished == true)
	lv.dialogue.stop()

	# Yeni tüy: kart + melek sözü, sonra kullanımı gösteren ipucu
	flow.tutorial_done = {}
	await open_level(LEVELS[1], true)
	h = lv.hints
	lv.unlock_ability("glide")
	for i in 120:
		if lv.unlock_popup.active:
			break
		await frames(1)
	check("yeni tüy: yetenek kartı açıldı", lv.unlock_popup.active)
	lv.unlock_popup.close()
	await frames(4)
	lv.dialogue.stop()
	await frames(3)
	h.request("glide")
	await frames(4)
	check("yeni tüy: 'glide' ipucu gösteriliyor", h.current == "glide", h.current)
	p.action_used.emit("glide")
	await frames(4)
	check("yeni tüy: kullanınca tamamlandı", h.is_done("glide"))


# =====================================================================
# Kaydet / yükle
# =====================================================================

func _test_save() -> void:
	gm.delete_save()
	check("kayıt: başta kayıt yok", not gm.has_save() and gm.save_info().is_empty())
	flow.start_new_game()
	await _level_ready(LEVELS[0])
	lv.skip_intro()
	await frames(5)
	check("kayıt: oyun yeni (kayıt hâlâ yok)", not gm.has_save())
	var cps := get_nodes_checkpoints()
	check("level'da 5 kontrol noktası (editörde yerleştirilmiş)", cps.size() == 5, cps.size())

	var cp2: Node2D = lv.ent("Checkpoint2")
	await put_at(cp2.global_position + Vector2(0, -25))
	await frames(10)
	check("kontrol noktası: değince fener yandı", cp2.active)
	check("kontrol noktası: kayıt yazıldı", gm.has_save())
	var info: Dictionary = gm.save_info()
	check("kayıt özeti: Part 1", info.get("level") == 1 and "Part 1" in info.get("summary", ""), info)
	check("kontrol noktası: doğma noktası oldu", p._spawn.distance_to(cp2.spawn_position()) < 2.0)
	check("kontrol noktası: 'Checkpoint saved' bildirimi", "Checkpoint saved" in lv.hud._toasts or lv.hud._toast_label.text == "Checkpoint saved",
			[lv.hud._toasts, lv.hud._toast_label.text])

	# Durumu değiştir, bir sonraki kontrol noktasında tekrar kaydet
	flow.story["child"] = "helped"
	flow.unlock_ability(Abilities.DOUBLE_JUMP)
	p.set_abilities(flow.abilities)
	p.items["rope"] = 2
	lv.quests.start("lamb", "The Runaway Lamb", "Catch the lamb in the meadow")
	var orb: Node2D = lv.ent("Orb1")
	await put_at(orb.global_position)
	await frames(60)
	check("ışık topu toplandı (kayda girecek)", lv._taken_orbs.has("Orb1") and lv.light_got > 0.0, lv._taken_orbs)
	var got_light: float = lv.light_got
	var cp3: Node2D = lv.ent("Checkpoint3")
	await put_at(cp3.global_position + Vector2(0, -25))
	await frames(10)
	var d: Dictionary = gm.game_data
	check("kayıt: kontrol noktası adı", d["checkpoint"] == "Checkpoint3", d["checkpoint"])
	check("kayıt: yetenekler", Abilities.DOUBLE_JUMP in d["abilities"], d["abilities"])
	check("kayıt: envanter", int(d["items"].get("rope", 0)) == 2, d["items"])
	check("kayıt: hikâye seçimi", d["story"].get("child") == "helped", d["story"])
	check("kayıt: quest ve toplanan top", d["level_state"]["quests"]["quests"].has("lamb") and "Orb1" in d["level_state"]["orbs"], d["level_state"])
	check("kayıt: dosya JSON olarak okunabilir", FileAccess.file_exists(SAVE))

	# Ana menü: Continue
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	for i in 40:
		await process_frame
	var menu := current_scene
	if menu.get("_intro") == true:   # uygulamanın ilk menüsü giriş ekranıyla açılır: bir tuşla geç
		await key(KEY_SPACE)
		await frames(5)
	var cont := _button(menu, "Continue")
	check("menü: kayıt varken Continue var", cont != null)
	check("menü: ilk düğme Continue ve seçili", root.gui_get_focus_owner() == cont, root.gui_get_focus_owner())
	check("menü: yeni oyun düğmesi 'New Game'", _button(menu, "New Game") != null and _button(menu, "Play") == null)
	var saved_label := menu.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return "Saved:" in l.text)
	check("menü: kayıt özeti gösteriliyor", not saved_label.is_empty())
	cont.pressed.emit()
	await _level_ready(LEVELS[0])
	await frames(10)
	var cp3b: Node2D = lv.ent("Checkpoint3")
	check("devam: oyuncu kontrol noktasında", p.global_position.distance_to(cp3b.spawn_position()) < 40.0,
			[p.global_position, cp3b.spawn_position()])
	check("devam: yetenekler geri geldi", p.can(Abilities.DOUBLE_JUMP) and not p.can(Abilities.DASH))
	check("devam: envanter", int(p.items.get("rope", 0)) == 2, p.items)
	check("devam: hikâye", flow.story.get("child") == "helped", flow.story)
	check("devam: quest geri geldi", lv.quests.has("lamb") and lv.quests.is_active("lamb"))
	check("devam: toplanan ışık topu geri gelmedi", lv.ent("Orb1") == null or lv.ent("Orb1").is_queued_for_deletion())
	check("devam: ışık sayacı", absf(lv.light_got - got_light) < 0.01, [lv.light_got, got_light])
	check("devam: melek zaten yanımızda, açılış yok", lv._met_angel and lv.angel.visible and p.x_max == INF and not is_instance_valid(lv._beacon))
	check("devam: fener yanık, öncekiler sönük", cp3b.active and not lv.ent("Checkpoint2").active)
	check("devam: kurtarılan çocuk tacı (melekte)", lv.angel._sprite.get_node_or_null("crown") != null)

	# Duraklatma menüsü: Load Checkpoint
	var pm: Control = lv.find_children("*", "Control", true, false).filter(
			func(n: Node) -> bool: return n.has_method("pause") and n.has_method("resume"))[0]
	pm.pause()
	await frames(4)
	var lb := _button(pm, "Load Checkpoint")
	check("pause: kayıt varken 'Load Checkpoint' görünür", lb.visible)
	p.global_position = Vector2(8000, 700)
	p.items["rope"] = 0
	lb.pressed.emit()
	await _level_ready(LEVELS[0])
	await frames(10)
	check("Load Checkpoint: kontrol noktasına döndü ve oyun devam ediyor", not paused and
			p.global_position.distance_to(lv.ent("Checkpoint3").spawn_position()) < 40.0 and int(p.items.get("rope", 0)) == 2)

	# Level 2 / 3 başında otomatik kayıt
	flow.start_new_game()
	flow.goto_level(2)
	await _level_ready(LEVELS[1])
	await frames(10)
	check("L2 başında otomatik kayıt", int(gm.save_info().get("level", 0)) == 2, gm.save_info())
	flow.goto_level(3)
	await _level_ready(LEVELS[2])
	await frames(10)
	check("L3 başında otomatik kayıt", int(gm.save_info().get("level", 0)) == 3, gm.save_info())
	# L3 kontrol noktasından devam (kuş/yavru bayrakları)
	lv._delivered = 1
	var c3: Node2D = lv.ent("Checkpoint2")
	await put_at(c3.global_position + Vector2(0, -25))
	await frames(10)
	check("L3: kontrol noktası kaydı (bayraklar)", int(gm.game_data["level_state"]["flags"].get("delivered", 0)) == 1, gm.game_data["level_state"])
	flow.continue_game()
	await _level_ready(LEVELS[2])
	await frames(10)
	check("L3: devam: bayraklar geri geldi", lv._delivered == 1 and p.global_position.distance_to(lv.ent("Checkpoint2").spawn_position()) < 40.0)

	# Hata ayıklama atlamasından sonra kayıt yazılmaz
	gm.delete_save()
	flow.goto_level(2, true)
	await _level_ready(LEVELS[1])
	await frames(10)
	check("debug atlama: level başı kaydı yazılmadı", not gm.has_save())
	var cp: Node2D = lv.ent("Checkpoint2")
	await put_at(cp.global_position + Vector2(0, -25))
	await frames(10)
	check("debug atlama: kontrol noktası kayıt yazmadı (gerçek kayıt korunur)", not gm.has_save() and not flow.saving_enabled)
	flow.start_new_game()
	check("yeni oyun: kayıt yeniden açıldı", flow.saving_enabled)
	await _level_ready(LEVELS[0])

	# Bozuk kayıt: yok sayılır, oyun çökmez
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	check("bozuk kayıt: geçersiz sayıldı", not gm.has_save() and gm.save_info().is_empty() and not gm.load_game())
	check("bozuk kayıt: Continue çalışmıyor ama çökmüyor", flow.continue_game() == false)
	f = FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string('{"version": 2, "level": 9}')
	f.close()
	check("geçersiz level'lı kayıt: yok sayıldı", not gm.has_save())
	gm.delete_save()
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	for i in 30:
		await process_frame
	check("menü: kayıt yokken Continue yok, 'Play' var", _button(current_scene, "Continue") == null and _button(current_scene, "Play") != null)


func get_nodes_checkpoints() -> Array:
	return get_nodes_in_group("checkpoints")


func _button(n: Node, text: String) -> Button:
	for b: Button in n.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


# =====================================================================
# Hata ayıklama araçları
# =====================================================================

func _test_debug() -> void:
	var dt: Node = root.get_node("DebugTools")
	await open_level(LEVELS[0])
	check("debug: hata ayıklama sürümünde açık", dt.enabled)
	await key(KEY_F1)
	check("debug: F1 paneli açtı", dt._panel.visible)
	await key(KEY_F1)
	check("debug: F1 paneli kapattı", not dt._panel.visible)

	var pts: Array = dt.route_points()
	check("debug: rota noktaları var", pts.size() > 5, pts.size())
	await put_at(pts[0].global_position)
	dt._route_i = -1
	dt.step_route(1)
	await frames(3)
	check("debug: sonraki rota noktasına ışınlandı (P01)", p.global_position.distance_to(pts[1].global_position) < 2.0,
			[p.global_position, pts[1].global_position])
	await key(KEY_PAGEDOWN)
	check("debug: PageDown sonraki noktaya", p.global_position.distance_to(pts[2].global_position) < 2.0, p.global_position)
	await key(KEY_PAGEUP)
	check("debug: PageUp önceki noktaya", p.global_position.distance_to(pts[1].global_position) < 2.0)
	dt.step_checkpoint()
	await frames(3)
	check("debug: kontrol noktasına ışınlandı", p.global_position.distance_to(lv.ent("Checkpoint1").global_position + Vector2(0, -25)) < 2.0 or
			get_nodes_checkpoints().any(func(c: Node2D) -> bool: return p.global_position.distance_to(c.global_position + Vector2(0, -25)) < 2.0))

	# Açılış bariyeri varken ışınlanma melek açılışını atlar (takılmaz)
	await open_level(LEVELS[0], false)
	check("debug: açılışta bariyer var", p.x_max < INF)
	dt._route_i = -1
	dt.step_route(1)
	await frames(5)
	check("debug: ışınlanma açılışı atladı, bariyer kalktı", p.x_max == INF and lv._met_angel and lv.angel.visible)

	# Ölümsüzlük
	await key(KEY_F3)
	check("debug: F3 ölümsüzlük", p.god and dt._god.button_pressed and dt._badge.visible and "GOD" in dt._badge.text)
	var before := p.global_position
	p.die()
	await frames(2)
	check("debug: ölümsüzken die() etkisiz", p.global_position.distance_to(before) < 1.0)
	p.global_position = Vector2(before.x, p.fall_limit + 100.0)
	await frames(3)
	check("debug: ölümsüz bile olsa haritadan düşünce başa döner", p.global_position.y < p.fall_limit)
	await key(KEY_F3)
	check("debug: F3 tekrar kapattı", not p.god)

	# Uçma (duvarlardan geçer)
	await key(KEY_F2)
	check("debug: F2 uçma açık", p.noclip)
	var ground_y: float = 18 * TILE + 100.0  # zeminin içi
	await put_at(Vector2(p.global_position.x, ground_y))
	var x0 := p.global_position.x
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	check("debug: uçarken zeminin içinde ilerliyor (çarpışma yok)", p.global_position.y > 18 * TILE and p.global_position.x > x0 + 100.0,
			p.global_position)
	await key(KEY_F2)
	check("debug: uçma kapandı", not p.noclip)

	# Yetenekler
	flow.abilities = []
	p.set_abilities([])
	await key(KEY_F4)
	check("debug: F4 tüm yetenekler açıldı", Abilities.UNLOCKABLE.all(func(id: String) -> bool: return p.can(id))
			and flow.abilities.size() == 4, flow.abilities)
	dt.set_ability(Abilities.DASH, false)
	check("debug: tek yetenek kapatıldı", not p.can(Abilities.DASH) and p.can(Abilities.GLIDE))
	dt.set_ability(Abilities.DASH, true)

	# Hikâye ve eşyalar
	dt.set_story("child", "skipped")
	check("debug: hikâye seçimi ayarlandı", flow.story.get("child") == "skipped")
	dt.give("wood", 3)
	check("debug: eşya verildi", int(p.items.get("wood", 0)) == 3)

	# Hız
	dt.set_time_scale(2.0)
	check("debug: hız ayarı", Engine.time_scale == 2.0 and "x2.00" in dt._badge.text + dt._speed_label.text)
	dt.set_time_scale(1.0)

	# Level atlama (kayıt kapanır)
	gm.delete_save()
	dt.go_level(2)
	await _level_ready(LEVELS[1])
	check("debug: level 2'ye atlandı", lv.level_index == 2)
	check("debug: atlama sonrası kayıt kapalı", not flow.saving_enabled and not gm.has_save())
	dt.restart_level()
	await _level_ready(LEVELS[1])
	check("debug: level yeniden başlatıldı", lv.level_index == 2)
	lv.finished = false
	dt.finish_level()
	await frames(5)
	check("debug: level bitirildi (cutscene'e geçiş)", current_scene.scene_file_path == flow.CUTSCENE_SCENE, current_scene.scene_file_path)
	flow.start_new_game()
	await _level_ready(LEVELS[0])

	# Yayın sürümünde kapalı, Ctrl+Shift+F1 ile açılır
	dt.enabled = false
	await key(KEY_F1)
	check("debug: kapalıyken F1 işlemez", not dt._panel.visible)
	await key(KEY_F1, true, true)
	check("debug: Ctrl+Shift+F1 yeniden açtı", dt.enabled)


# =====================================================================
# Squiggle + doodle tema
# =====================================================================

func _test_style() -> void:
	var settings: Node = root.get_node("SettingsManager")
	var theme := ThemeDB.get_project_theme()
	check("tema: proje teması el yazısı yazı tipi", theme != null and theme.default_font != null
			and theme.default_font.resource_path.ends_with("PatrickHand-Regular.ttf"))
	check("tema: düğme stili DoodleBox", theme.get_stylebox("normal", "Button") is DoodleBox)
	check("tema: panel stili DoodleBox", theme.get_stylebox("panel", "PanelContainer") is DoodleBox)
	check("tema: yazı tipi lisansı projede", FileAccess.file_exists("res://assets/fonts/PatrickHand-OFL.txt"))
	check("gölgelendirici dosyaları projede", ResourceLoader.exists("res://assets/shaders/ui_squiggle.gdshader")
			and ResourceLoader.exists("res://assets/shaders/pixelated_god_rays.gdshader"))

	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	for i in 30:
		await process_frame
	var groups := current_scene.find_children("*", "CanvasGroup", true, false)
	check("ana menü: arayüz bir Squiggle grubunun içinde", groups.size() >= 1)
	var gmat: ShaderMaterial = groups[0].material
	check("squiggle: ui_squiggle gölgelendiricisi ve gürültü dokusu", gmat != null and gmat.shader.resource_path.ends_with("ui_squiggle.gdshader")
			and gmat.get_shader_parameter("noise") != null)
	check("squiggle: açıkken titreşim gücü > 0", float(gmat.get_shader_parameter("strength")) > 0.0)
	var host: Control = groups[0].get_child(0)
	check("squiggle: ev sahibi Control görünür alanı kaplıyor", host.size.is_equal_approx(current_scene.get_viewport().get_visible_rect().size), host.size)
	var focus := root.gui_get_focus_owner()
	check("squiggle: gruba rağmen odak ve klavye gezinmesi çalışıyor", focus is Button)
	settings.set_setting("ui_wobble", false)
	check("ayar: Squiggly UI kapalı -> strength 0", float(gmat.get_shader_parameter("strength")) == 0.0 and not Squiggle.enabled)
	settings.set_setting("ui_wobble", true)
	check("ayar: Squiggly UI açık -> strength geri", float(gmat.get_shader_parameter("strength")) > 0.0 and Squiggle.enabled)

	await open_level(LEVELS[0])
	check("level: HUD, diyalog ve ipuçları Squiggle grubunda", lv.hud.find_children("*", "CanvasGroup", true, false).size() == 1
			and lv.dialogue.find_children("*", "CanvasGroup", true, false).size() == 1
			and lv.hints.find_children("*", "CanvasGroup", true, false).size() == 1)
	var pm: Control = lv.find_children("*", "Control", true, false).filter(
			func(n: Node) -> bool: return n.has_method("pause") and n.has_method("resume"))[0]
	check("level: duraklatma menüsü Squiggle grubunda", pm.find_children("*", "CanvasGroup", true, false).size() == 1)
	check("level: alt ortada tuş ipucu çubuğu YOK (HUD'da eski çubuk kalkmış)", lv.hud.get("_hints") == null)

	# Doodle çizim yardımcıları
	var box := Doodle.box_points(Rect2(0, 0, 200, 80), 12.0, 2.0, 5)
	var box2 := Doodle.box_points(Rect2(0, 0, 200, 80), 12.0, 2.0, 5)
	check("doodle: aynı tohum aynı şekil", box == box2 and box.size() > 20)
	check("doodle: farklı tohum farklı şekil", Doodle.box_points(Rect2(0, 0, 200, 80), 12.0, 2.0, 6) != box)
	var ring := Doodle.circle_poly(Vector2.ZERO, Vector2.ONE * 30.0, 1.0, 3, 20)
	check("doodle: dolgu halkası kapalı ve tekrarsız", ring.size() == 20 and not ring[0].is_equal_approx(ring[ring.size() - 1]))
	check("doodle: tik çizgisi", Doodle.tick_points(Vector2.ZERO, 20.0).size() > 6)

	# Yetenek ekranı: tüy yeteneklerinin kilidi ve hareket diyagramı
	var am := AbilitiesMenu.new()
	root.add_child(am)
	await frames(6)
	check("yetenekler: 11 düğüm (4 tüy + 7 temel)", am.find_children("Node_*", "Control", true, false).size() == 11)
	for id in ["jump", "double_jump", "glide", "dash", "updraft", "wall_jump", "slide", "pound", "drop", "interact", "move"]:
		var sp := MoveDiagram.spec(id)
		check("hareket diyagramı: %s yolu ve tuş anı var" % id, sp["path"].size() >= 2 and not sp["marks"].is_empty(), sp)
	am.queue_free()


# =====================================================================
# Diyalog seçenekleri
# =====================================================================

func _wait_options(d: DialogueBox) -> void:
	for i in 300:
		if d._asking() and d._opts.visible:
			return
		await frames(1)
		if d.active and not d._asking() or (d._asking() and not d._opts.visible and i % 20 == 19):
			await tap("interact", 2)


func _test_dialogue() -> void:
	await open_level(LEVELS[0])
	var d: DialogueBox = lv.dialogue
	var picked := [-1]
	var opts6 := ["The forest road", "The old well", "Back to the village", "Up the mountain", "Over the river", "Nowhere in particular"]
	d.ask("ANGEL", "Which way, mortal?", opts6, func(i: int) -> void: picked[0] = i)
	await _wait_options(d)
	check("6 seçenek: seçenek paneli açıldı", d._opt_panel.visible and d._opts.get_child_count() == 6, d._opts.get_child_count())
	check("6 seçenek: iki sütun (3 satır), balonu taşmıyor", d._opts.columns == 2)
	var vp := lv.get_viewport().get_visible_rect()
	await frames(3)
	var r := Rect2(d._opt_panel.global_position, d._opt_panel.size)
	check("seçenek paneli ekrana sığıyor", vp.grow(1.0).encloses(r), [r, vp])
	var bubble := Rect2(d._panel.global_position, d._panel.size)
	check("seçenek paneli konuşma balonunun dışında ve altında", r.position.y >= bubble.end.y, [r, bubble])
	check("seçenekler panelin içinde (hiçbiri dışarı taşmıyor)", d._opts.get_children().all(func(c: Control) -> bool: return r.grow(1.0).encloses(Rect2(c.global_position, c.size))))
	var row0: Control = d._opts.get_child(0).get_child(0)
	var row1: Control = d._opts.get_child(1).get_child(0)
	check("seçili satırda ok var, diğerlerinde yok", row0.get_child(0).modulate.a == 1.0 and row1.get_child(0).modulate.a == 0.0)
	await tap("move_right")
	check("sağ: bir sonraki seçenek", d._sel == 1, d._sel)
	await tap("down")
	check("aşağı: bir alt satır (iki sütunda +2)", d._sel == 3, d._sel)
	await tap("ui_up")
	check("yukarı: bir üst satır", d._sel == 1, d._sel)
	await tap("ui_up")
	check("ilk satırdan yukarı: aynı sütunun son satırı", d._sel == 5, d._sel)
	await tap("move_left")
	check("sol: bir önceki", d._sel == 4, d._sel)
	# Zıplama (W / yukarı ok / boşluk) artık seçenek seçerken gezinme/ onay karışmasın: jump onaylamaz
	var before := d._sel
	await tap("jump")
	check("zıplama tuşu seçeneği onaylamıyor", d.active and picked[0] == -1 and d._sel == before)
	await tap("ui_accept")
	await frames(5)
	check("onay tuşu (Boşluk/Enter/A) seçti", picked[0] == 4, picked[0])
	check("seçimden sonra panel kapandı", not d._opt_panel.visible and not d._opts.visible)
	await frames(30)

	# Üç seçenek: tek sütun
	picked[0] = -1
	d.ask("ANGEL", "Pick one.", ["Yes", "No", "Maybe so"], func(i: int) -> void: picked[0] = i)
	await _wait_options(d)
	check("3 seçenek: tek sütun", d._opts.columns == 1 and d._opts.get_child_count() == 3)
	await tap("down")
	check("tek sütunda aşağı: bir sonraki", d._sel == 1)
	# Fare: üstüne gelince seç, tıklayınca onayla
	d._hover_option(2)
	check("fare üstüne gelince seçildi", d._sel == 2)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	d._option_input(click, 0)
	await frames(5)
	check("fare tıklaması seçti", picked[0] == 0, picked[0])
	await frames(30)

	# İki seçenek (mevcut sohbetler): çalışıyor ve geriye uyumlu (sağ/sol)
	picked[0] = -1
	d.ask("ANGEL", "Two?", ["A", "B"], func(i: int) -> void: picked[0] = i)
	await _wait_options(d)
	await tap("move_right")
	await tap("interact")
	await frames(5)
	check("2 seçenek: sağ + etkileşim", picked[0] == 1, picked[0])
	await frames(30)


# =====================================================================
# Yetenekler ekranı: kısayol, ipucu, sabit boyut
# =====================================================================

func _pause_menu() -> Control:
	return lv.find_children("*", "Control", true, false).filter(
			func(n: Node) -> bool: return n.has_method("pause") and n.has_method("resume"))[0]


func _test_abilities_ui() -> void:
	await open_level(LEVELS[0], true, [Abilities.DOUBLE_JUMP])
	var pm := _pause_menu()
	check("kısayol eylemi tanımlı: Tab ve kolda Back", InputMap.has_action("abilities")
			and InputMap.action_get_events("abilities").any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_TAB)
			and InputMap.action_get_events("abilities").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_BACK))
	await key(KEY_TAB)
	check("Tab: oyundan doğrudan yetenekler ekranı açıldı", pm.visible and paused and pm.find_children("*", "Control", true, false).any(func(n: Node) -> bool: return n is AbilitiesMenu and not n.is_queued_for_deletion()))
	var am: AbilitiesMenu = pm.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is AbilitiesMenu)[0]
	check("yetenekler ekranı kapatma tuşlarını söylüyor (Tab / Esc)", glyphs_in(am._hint_row).any(func(g: InputGlyph) -> bool: return g.text == "Tab") and
			glyphs_in(am._hint_row).any(func(g: InputGlyph) -> bool: return g.text == "Esc"))
	# Sabit boyut: hangi yetenek seçilirse seçilsin sayfa aynı boyutta
	var sizes := {}
	var page: Control = am.find_child("Node_jump", true, false).get_parent().get_parent().get_parent()
	for id in ["double_jump", "glide", "dash", "updraft", "wall_jump", "slide", "pound", "drop", "move", "interact", "jump"]:
		am.find_child("Node_" + id, true, false).grab_focus()
		await frames(3)
		sizes[page.size] = true
	check("yetenekler sayfası her hareket için aynı boyutta", sizes.size() == 1 and sizes.keys()[0] == Vector2(1080, 560), sizes.keys())
	var vp := lv.get_viewport().get_visible_rect().size
	check("yetenekler sayfası ekrana sığıyor", page.size.x <= vp.x and page.size.y <= vp.y, [page.size, vp])
	var diag: MoveDiagram = am.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is MoveDiagram)[0]
	check("hareket diyagramı çerçeveyi taşırmıyor (kırpılıyor)", diag.clip_contents)
	await key(KEY_TAB)
	check("Tab tekrar: kapandı ve oyun devam ediyor", not pm.visible and not paused)

	# Konuşma sırasında kısayol açmaz
	lv.dialogue.play([["ANGEL", "..."]])
	await frames(4)
	await key(KEY_TAB)
	check("konuşma sürerken Tab yetenekler ekranını açmıyor", not pm.visible)
	lv.dialogue.stop()
	await frames(20)

	# Duraklatma menüsü düğmesinde tuş glifi
	pm.pause()
	await frames(4)
	var ab_btn := _button(pm, "Abilities & Skills")
	var glyph := glyphs_in(ab_btn)
	check("pause: 'Abilities & Skills' düğmesinde klavye tuşu (Tab)", glyph.size() == 1 and glyph[0].text == "Tab", glyph.map(func(g: InputGlyph) -> String: return g.text))
	await switch_to_pad()
	glyph = glyphs_in(ab_btn)
	check("pause: kola geçince düğmedeki tuş Back", glyph.size() == 1 and glyph[0].text == "Back", glyph.map(func(g: InputGlyph) -> String: return g.text))
	await switch_to_keyboard()
	pm.resume()
	await frames(5)

	# Yeni tüy: kartta kısayol, sonra ipucu
	var h: TutorialHints = lv.hints
	lv.unlock_ability(Abilities.GLIDE)
	for i in 120:
		if lv.unlock_popup.active:
			break
		await frames(1)
	var pg := glyphs_in(lv.unlock_popup)
	check("yeni yetenek kartı: yetenekler ekranı kısayolunu söylüyor", pg.any(func(g: InputGlyph) -> bool: return g.text == "Tab"), pg.map(func(g: InputGlyph) -> String: return g.text))
	lv.unlock_popup.close()
	await frames(4)
	await finish_dialogue()   # meleğin sözü (gerçekte oyuncu ilerletir); bitince ipuçları istenir
	await frames(5)
	check("yeni yetenek: önce kendi ipucu (glide), sırada 'abilities'", h.current == "glide" and "abilities" in h._queue, [h.current, h._queue])
	p.action_used.emit("glide")
	await frames(120)
	check("glide bitince 'abilities' kısayol ipucu geldi", h.current == "abilities", h.current)
	check("kısayol ipucunda Tab görünüyor", glyphs_in(h._card).any(func(g: InputGlyph) -> bool: return g.text == "Tab"))
	await key(KEY_TAB)
	check("yetenekler ekranı açılınca kısayol ipucu tamamlandı", h.is_done("abilities"))
	await key(KEY_TAB)


# =====================================================================
# Dünya: paralaks, ağaç evleri, bulut rafları, sadeleştirme
# =====================================================================

func _test_world() -> void:
	var counts := {}
	for i in LEVELS.size():
		await open_level(LEVELS[i], true, Abilities.at_level_start(i + 1))
		var bd: ParallaxBackdrop = null
		for c in lv.get_children():
			if c is ParallaxBackdrop:
				bd = c
		check("L%d: paralaks manzarası var (%s)" % [i + 1, lv.backdrop], bd != null and lv.backdrop != "none")
		await frames(10)
		check("L%d: en az 4 katman" % [i + 1], bd._layers.size() >= 4, bd._layers.size())
		check("L%d: gölge/çarpışma yok (sadece görsel)" % [i + 1], bd.find_children("*", "CollisionObject2D", true, false).is_empty())
		# Kamera gidince uzak katmanlar yakınlardan yavaş kayar
		var cam_x0: float = lv.cam.get_screen_center_position().x
		var pos0: Array = bd._layers.map(func(l: Dictionary) -> float: return (l["node"] as Node2D).position.x)
		p.global_position += Vector2(900, 0) if i != 1 else Vector2(0, 0)
		if i == 1:
			p.global_position += Vector2(0, -900)
		p.reset_physics_interpolation()
		await frames(40)
		lv.cam.reset_smoothing()
		await frames(10)
		if i != 1:
			# Ekranda görünen kayma = kamera - katmanın dünya kayması: uzak katman az, yakın katman çok kayar
			var apparent: Array = []
			var cam_dx: float = absf(lv.cam.get_screen_center_position().x - cam_x0)
			for k in bd._layers.size():
				apparent.append(cam_dx - absf((bd._layers[k]["node"] as Node2D).position.x - pos0[k]))
			check("L%d: uzak katmanlar yakınlardan yavaş kayıyor" % [i + 1], cam_dx > 100.0 and apparent[0] < apparent[bd._layers.size() - 1]
					and apparent.all(func(m: float) -> bool: return m > -2.0 and m <= cam_dx + 2.0), [cam_dx, apparent])
		var cps := get_nodes_checkpoints().size()
		var orbs := lv.find_children("*", "Area2D", true, false).filter(func(n: Node) -> bool: return n.is_in_group("light_orbs") or n.has_method("_fly_step")).size()
		counts[i + 1] = [cps, orbs]
		check("L%d: 5 kontrol noktası" % [i + 1], cps == 5, cps)
	check("sadeleştirme: Level 1'de ışık topu sayısı azaldı (<= 10)", counts[1][1] <= 10, counts)
	check("sadeleştirme: Level 2'de ışık topu sayısı azaldı (<= 8)", counts[2][1] <= 8, counts)

	# Level 1: ağaç evleri (plank basamaklar -> güverte -> top)
	await open_level(LEVELS[0])
	var oneway: TileMapLayer = lv.get_node("OneWay")
	var houses := lv.find_children("OrbTop*", "Area2D", true, false)
	check("L1: ağaç evi topları var (en az 3)", houses.size() >= 3, houses.size())
	for orb: Node2D in houses:
		var tx := int(orb.position.x / TILE)
		var ty := int(orb.position.y / TILE)
		# topun altında güverte (aynı sütunda, hemen altında plank)
		var deck := false
		for dy in range(0, 3):
			if oneway.get_cell_source_id(Vector2i(tx, ty + dy)) != -1:
				deck = true
		check("%s: topun altında güverte" % orb.name, deck)
		# basamaklar: güverteden aşağı en fazla 2 satır arayla 16. satıra iniyor (tek zıplama 2.8 tile)
		var rows := {}
		for c in oneway.get_used_cells():
			if c.x >= tx - 9 and c.x <= tx + 3 and c.y >= 12 and c.y <= 16:
				rows[c.y] = true
		check("%s: 16 / 14 / 12. satırlarda basamak planklar" % orb.name, rows.has(16) and rows.has(14) and rows.has(12), rows.keys())
	# Fizik: ilk basamağa gerçekten çıkılabiliyor
	var first: Node2D = houses[houses.size() - 1]
	var ftx := int(first.position.x / TILE)
	var step_x := 9999
	for c in oneway.get_used_cells():
		if c.y == 16 and c.x >= ftx - 10 and c.x <= ftx:
			step_x = mini(step_x, c.x)
	await put_at(Vector2(step_x * TILE + TILE / 2.0, 18 * TILE - 25))
	Input.action_press("jump")
	await frames(14)
	Input.action_release("jump")
	await frames(40)
	check("L1: yerden 16. satırdaki ilk basamağa zıplanıyor (ayakta, plank üstünde)", p.is_on_floor() and p.global_position.y < 17 * TILE, p.global_position / TILE)

	# Level 3: alt bulut rafları (yeni yürünebilir katman)
	await open_level(LEVELS[2], true, Abilities.at_level_start(3))
	var shelf_orbs := lv.find_children("OrbShelf*", "Area2D", true, false)
	check("L3: 4 bulut rafı (her birinde top)", shelf_orbs.size() == 4, shelf_orbs.size())
	var ground: TileMapLayer = lv.get_node("Ground")
	var o0: Node2D = shelf_orbs[0]
	var sx := int(o0.position.x / TILE)
	check("L3: raf katı zemin (30-31. satır)", ground.get_cell_source_id(Vector2i(sx, 30)) != -1 and ground.get_cell_source_id(Vector2i(sx, 31)) != -1)
	await put_at(Vector2(sx * TILE, 27 * TILE))
	await frames(60)
	check("L3: rafın üstüne düşen oyuncu ayakta duruyor (ölmedi, alt tabaka)", p.is_on_floor() and absf(p.global_position.y - (30 * TILE - 25)) < 6.0, p.global_position / TILE)
	var back: TileMapLayer = lv.get_node("Background")
	check("L3: arka planda cennet sütunları (çarpışmasız)", back.get_used_cells().size() > 60 and not back.collision_enabled, back.get_used_cells().size())

	# Kesme sahnesi: merdiven basamak basamak (uçmuyorlar)
	flow.story = {}
	flow.play_cutscene("mountain_to_clouds", 3)
	await frames(120)
	var cut := current_scene
	check("cutscene: ışık merdiveni kurulu (9 basamak)", _art_names(cut).count("light_step.png") == 9, _art_names(cut))
	check("cutscene: basamak zıplama yardımcısı var", cut.has_method("_hop"))
	flow.start_new_game()
	await _level_ready(LEVELS[0])


# =====================================================================
# Yetenek efektleri
# =====================================================================

## Levelde (oyuncunun kardeşi olarak) şu shader'ı kullanan düğüm sayısı
func _shader_nodes(shader_name: String) -> int:
	var n := 0
	for c in lv.get_children():
		var m = c.get("material")
		if m is ShaderMaterial and m.shader != null and m.shader.resource_path.ends_with(shader_name):
			n += 1
	return n


func _particle_bursts() -> int:
	var n := 0
	for c in lv.get_children():
		if c is CPUParticles2D and c.one_shot:
			n += 1
	return n


func _sprite_shader() -> String:
	var m = p.sprite().material
	return (m as ShaderMaterial).shader.resource_path.get_file() if m is ShaderMaterial else ""


func _test_effects() -> void:
	await open_level(LEVELS[0], true, Abilities.UNLOCKABLE)
	var fx := p.get_node_or_null("FX") as PlayerFX
	check("efekt: oyuncuda PlayerFX var", fx != null)
	if fx == null:
		return
	var ground := p.global_position
	await frames(30)
	check("efekt: kanatlar başta gizli", not fx._wing_near.visible and not fx._wing_far.visible)
	check("efekt: kanat dokusu çizildi", Fx.wing().get_size().x > 10)
	check("efekt: parçacık dokuları çizildi", Fx.feather().get_size() == Vector2(7, 13) and Fx.puff().get_size() == Vector2(5, 5))

	# --- Sola bakınca sprite aynalanır (flip_h yerine ölçek: smear shader'ı flip_h ile çalışmaz)
	Input.action_press("move_left")
	await frames(8)
	check("efekt: sola bakınca sprite ölçeği ters", p.sprite().scale.x < 0.0, p.sprite().scale)
	release_all()
	Input.action_press("move_right")
	await frames(12)
	check("efekt: sağa bakınca sprite ölçeği düz", p.sprite().scale.x > 0.0, p.sprite().scale)
	release_all()
	await put_at(ground)

	# --- Zıplama: toz + uzama, sonra normale döner
	var bursts0 := _particle_bursts()
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check("efekt: zıplayınca toz patlaması", _particle_bursts() > bursts0)
	check("efekt: zıplayınca gövde uzar", p.squash.y > 1.05, p.squash)
	await frames(30)
	check("efekt: uzama kısa sürede 1'e döner", p.squash.is_equal_approx(Vector2.ONE), p.squash)
	await put_at(ground)

	# --- Çift zıplama: altın halka + tüy/kıvılcım + kanat çırpma
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	await frames(14)
	var rings0 := _shader_nodes("fx_ring.gdshader")
	var bursts1 := _particle_bursts()
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check("efekt: çift zıplamada halkalar", _shader_nodes("fx_ring.gdshader") >= rings0 + 2, _shader_nodes("fx_ring.gdshader"))
	check("efekt: çift zıplamada tüy ve kıvılcım", _particle_bursts() >= bursts1 + 2, _particle_bursts())
	check("efekt: çift zıplamada kanatlar çırpılır", fx._wing_hold > 0.0 and fx._wing_near.visible)
	await frames(60)
	await put_at(ground)

	# --- Dash: smear, soluk afterimage'ler, hız çizgileri, halka
	Input.action_press("move_right")
	await frames(10)
	var rings1 := _shader_nodes("fx_ring.gdshader")
	var ghosts0 := _shader_nodes("fx_pixel_dissolve.gdshader")
	Input.action_press("dash")
	await frames(2)
	Input.action_release("dash")
	await frames(3)
	check("efekt: dash sırasında sprite'ta smear shader'ı", _sprite_shader() == "fx_motion_smear.gdshader", _sprite_shader())
	check("efekt: dash'te afterimage'ler (piksel sönmeli)", _shader_nodes("fx_pixel_dissolve.gdshader") > ghosts0)
	check("efekt: dash halkası", _shader_nodes("fx_ring.gdshader") > rings1)
	var smear := p.sprite().material as ShaderMaterial
	check("efekt: smear hızı oyuncu hızına bağlı", smear != null and (smear.get_shader_parameter("velocity") as Vector2).length() > 100.0)
	release_all()
	await frames(40)
	check("efekt: dash bitince smear kalkar", _sprite_shader() == "", _sprite_shader())
	await put_at(ground)

	# --- Yere çakılma: yüksekten S; kor izi + smear, çarpınca şok dalgası
	p.global_position = ground + Vector2(0, -260)
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	await frames(6)
	var landed := []
	p.landed.connect(func(speed: float, pounded: bool) -> void: landed.append([speed, pounded]))
	Input.action_press("down")
	await frames(2)
	Input.action_release("down")
	await frames(4)
	check("efekt: çakılırken kor çizgileri", fx._pound_trail.emitting)
	check("efekt: çakılırken smear + uzamış gövde", _sprite_shader() == "fx_motion_smear.gdshader" and p.squash.y > 1.1, _sprite_shader())
	var rings2 := _shader_nodes("fx_ring.gdshader")
	for i in 90:
		if not landed.is_empty():
			break
		await frames(1)
	check("efekt: çakılma inişi 'landed' ile bildirildi (pounded)", landed.size() == 1 and landed[0][1] == true and landed[0][0] > 600.0, landed)
	check("efekt: çakılınca şok dalgası halkaları", _shader_nodes("fx_ring.gdshader") >= rings2 + 2, _shader_nodes("fx_ring.gdshader"))
	check("efekt: çakılınca toz, enkaz ve kıvılcım", _particle_bursts() >= 4, _particle_bursts())
	await frames(40)
	check("efekt: çakılma bitince smear kalkar", _sprite_shader() == "", _sprite_shader())
	check("efekt: çakılınca sprite normal boyuta döner (takılı kalmaz)", p.squash.is_equal_approx(Vector2.ONE) and p.sprite().scale.is_equal_approx(Vector2(3, 3)), [p.squash, p.sprite().scale])
	await put_at(ground)

	# --- Normal iniş: hıza göre toz
	for i in 200:   # önceki patlamaların süresi dolsun
		if _particle_bursts() == 0:
			break
		await frames(1)
	landed.clear()
	p.global_position = ground + Vector2(0, -180)
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	var b2 := _particle_bursts()
	for i in 90:
		if not landed.is_empty():
			break
		await frames(1)
	check("efekt: düşünce iniş bildirilir (pounded değil)", landed.size() == 1 and landed[0][1] == false, landed)
	check("efekt: inişte toz", _particle_bursts() > b2)
	await frames(30)
	await put_at(ground)

	# --- Süzülme: kanatlar açılır, hava çizgileri
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	await frames(30)
	Input.action_press("jump")
	await frames(35)
	check("efekt: süzülürken kanatlar açık", p.is_gliding() and fx._wing_amount > 0.8 and fx._wing_near.visible, [p.is_gliding(), fx._wing_amount])
	check("efekt: süzülürken hava çizgileri", fx._glide_streaks.emitting)
	release_all()
	await frames(60)
	check("efekt: yere inince kanatlar kapanır", fx._wing_amount < 0.05 and not fx._wing_near.visible, fx._wing_amount)
	await put_at(ground)

	# --- Kayma: toz izi + smear
	Input.action_press("move_right")
	await frames(12)
	Input.action_press("down")
	await frames(2)
	Input.action_release("down")
	await frames(6)
	check("efekt: kayarken toz izi", fx._slide_dust.emitting)
	check("efekt: kayarken smear", _sprite_shader() == "fx_motion_smear.gdshader", _sprite_shader())
	release_all()
	await frames(60)
	check("efekt: kayma bitince smear kalkar", _sprite_shader() == "", _sprite_shader())

	# --- Tüy alınca: ışık sütunu + halka
	await open_level(LEVELS[0], true, [])
	var feather: Node = null
	for f in get_nodes_in_group("feathers"):
		feather = f
		break
	check("efekt: 1. levelde tüy var", feather != null)
	if feather != null:
		var ents := feather.get_parent()
		await put_at(feather.global_position)
		await frames(10)
		var pillars := 0
		for c in ents.get_children():
			if c is ColorRect and c.material is ShaderMaterial and (c.material as ShaderMaterial).shader.resource_path.ends_with("fx_light_pillar.gdshader"):
				pillars += 1
		check("efekt: tüy alınınca ışık sütunu", pillars >= 1, pillars)

	# --- Yukarı akım: 3. levelde rüzgar sütunu + ışık sütunu aurası
	await open_level(LEVELS[2], true, Abilities.UNLOCKABLE)
	fx = p.get_node("FX") as PlayerFX
	var zone: Area2D = null
	for n in lv.find_children("*", "Area2D", true, false):
		var fv = n.get("force")
		if fv != null and fv.y < 0.0:
			zone = n
			break
	check("efekt: 3. levelde yukarı akım bölgesi var", zone != null)
	if zone != null:
		var wind_rect: ColorRect = null
		for c in zone.get_children():
			if c is ColorRect:
				wind_rect = c
		check("efekt: rüzgar bölgesi fx_wind shader'ı kullanır", wind_rect != null and wind_rect.material is ShaderMaterial
				and (wind_rect.material as ShaderMaterial).shader.resource_path.ends_with("fx_wind.gdshader"))
		await put_at(zone.global_position + Vector2(zone.size.x / 2.0, zone.size.y - 80.0))
		Input.action_press("jump")
		await frames(40)
		check("efekt: yukarı akımda yükselirken", p.riding_updraft(), p.riding_updraft())
		check("efekt: yukarı akım ışık sütunu açık", fx._aura.visible and fx._aura.modulate.a > 0.5, [fx._aura.visible, fx._aura.modulate.a])
		check("efekt: yukarı akım kıvılcımları", fx._updraft_sparks.emitting)
		release_all()
		await put_at(zone.global_position + Vector2(-400, 0))
		await frames(30)
		check("efekt: akımdan çıkınca ışık sütunu söner", not fx._aura.visible or fx._aura.modulate.a < 0.1, fx._aura.modulate.a)


# =====================================================================
# Sonlar ve rozetler
# =====================================================================

## Esc / Start basışı (Input.action_press olay üretmez; cutscene _unhandled_input dinler)
func _press_pause() -> void:
	var ev := InputEventAction.new()
	ev.action = "pause"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)


func _scene_is(path: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == path


func _wait_scene(path: String, max_frames := 900) -> void:
	for i in max_frames:
		if _scene_is(path):
			break
		await process_frame
	await frames(5)


## Sonu başlat, sahneyi biraz oynat, Esc ile atla, bitiş kartını doğrula, bir tuşla menüye dön
func _run_ending_skip(id: String, award: bool) -> void:
	flow.play_ending(id, award)
	await _wait_scene("res://scenes/cutscenes/ending.tscn")
	check("son: %s sahnesi açıldı" % id, _scene_is("res://scenes/cutscenes/ending.tscn") and flow.pending_cutscene == "ending_" + id)
	await frames(240)
	var sc := current_scene
	check("son: %s: kapı, bekçi ve oyuncu kuruldu" % id, sc._gate != null and sc.get_child_count() > 10, sc.get_child_count())
	var names := _art_names(sc)
	check("son: %s: gökyüzü, bulut zemini ve kapı piksel-art" % id, ("heaven_sky.png" in names and "cloud_floor_l.png" in names
			and "cloud_floor_r.png" in names and "gate_frame.png" in names and "gate_door.png" in names), names)
	await _press_pause()
	for i in 400:
		if sc.get("_card_open") == true:
			break
		await process_frame
	check("son: %s: bitiş kartı açıldı" % id, sc.get("_card_open") == true)
	var badge: EndingBadge = null
	for c in sc.find_children("*", "EndingBadge", true, false):
		badge = c
	check("son: %s: kartta rozet var" % id, badge != null and badge.ending == id and badge.earned, id)
	var texts := []
	for l in sc.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	check("son: %s: kartta adı ve türü yazıyor" % id, StoryData.ENDINGS[id]["name"] in texts and StoryData.ENDINGS[id]["kind"] in texts, texts)
	if award:
		check("son: %s: rozet durumu yazıyor (%s)" % [id, "yeni" if flow.ending_is_new else "tekrar"],
				("Badge earned!" in texts) == flow.ending_is_new, texts)
	await frames(4)
	# kartta çok erken basılan tuş sayılmaz (yanlışlıkla atlanmasın)
	await key(KEY_SPACE)
	await frames(4)
	check("son: %s: kart açılır açılmaz basılan tuş yok sayıldı" % id, _scene_is("res://scenes/cutscenes/ending.tscn") and sc._card_t < 1.6, sc._card_t)
	for i in 600:   # kartın kendi sayacı dolsun (gerçek zaman)
		if sc._card_t > 1.8:
			break
		await process_frame
	await key(KEY_SPACE)
	await _wait_scene("res://scenes/ui/main_menu.tscn")
	check("son: %s: karttan sonra ana menüye dönüldü" % id, _scene_is("res://scenes/ui/main_menu.tscn"), current_scene.scene_file_path)


func _test_endings() -> void:
	# --- Hikâyeden son seçimi
	check("son: yardım sayısı -> son (0 fall, 1-2 betrayal, 3 wings)",
			StoryData.ending_id(0) == "fall" and StoryData.ending_id(1) == "betrayal"
			and StoryData.ending_id(2) == "betrayal" and StoryData.ending_id(3) == "wings")
	check("son: üç son tanımlı (ad, tür, söz)", StoryData.ENDING_ORDER.size() == 3 and StoryData.ENDING_ORDER.all(func(id: String) -> bool:
			var e: Dictionary = StoryData.ENDINGS[id]
			return e.has("name") and e.has("kind") and e.has("line")))
	flow.story = {"child": "helped", "climber": "skipped", "spirit": "helped"}
	check("son: GameFlow yardım sayısını ve sonu doğru bulur", flow.helped_count() == 2 and flow.ending_for_story() == "betrayal")
	flow.story = {}
	check("son: hiç seçim yoksa 'fall'", flow.helped_count() == 0 and flow.ending_for_story() == "fall")
	check("son: Kapı Bekçisi'nin görünümü var", PixelArt.look("gatekeeper").size() == 2)

	# --- Profil: kalıcı rozetler (testlerde kayıt yoluna bitişik ayrı dosya)
	gm.reset_profile()
	check("profil: testte gerçek profile dokunulmaz (ayrı dosya)", gm.profile_path() != GameManager.DEFAULT_PROFILE_PATH and gm.profile_path().ends_with(".profile"), gm.profile_path())
	check("profil: başta rozet yok", gm.earned_endings().is_empty() and not gm.has_ending("wings"))
	check("profil: ilk kazanış 'yeni'", gm.unlock_ending("wings") == true and gm.has_ending("wings"))
	check("profil: tekrar kazanış 'yeni' değil, sayaç artar", gm.unlock_ending("wings") == false and int(gm.profile["endings"]["wings"]["count"]) == 2)
	check("profil: bilinmeyen son yok sayılır", gm.unlock_ending("nope") == false and not gm.has_ending("nope"))
	gm.unlock_ending("fall")
	check("profil: kazanılanlar ENDING_ORDER sırasında", gm.earned_endings() == ["wings", "fall"], gm.earned_endings())
	gm.load_profile()   # diskten tekrar oku: kalıcı mı
	check("profil: diske yazıldı, yeniden okununca duruyor", gm.has_ending("wings") and gm.has_ending("fall") and int(gm.profile["endings"]["wings"]["count"]) == 2)
	check("profil: yeni oyun / kaydı silmek rozetleri silmez", (func() -> bool:
			gm.new_session()
			gm.delete_save()
			return gm.has_ending("wings")).call())
	check("profil: kötü sondan sonra 'yine mi sen' bir kez söylenir", gm.consume_again() == true and gm.consume_again() == false)
	var f := FileAccess.open(gm.profile_path(), FileAccess.WRITE)
	f.store_string("{ bozuk json")
	f.close()
	gm.load_profile()
	check("profil: bozuk dosya yok sayılır, oyun çökmez", gm.earned_endings().is_empty())
	gm.reset_profile()

	# --- Rozet kontrolü
	var badges := []
	for id: String in StoryData.ENDING_ORDER:
		for earned in [true, false]:
			var b := EndingBadge.new()
			b.ending = id
			b.earned = earned
			b.size = Vector2(80, 90)
			root.add_child(b)
			badges.append(b)
	await frames(3)
	check("rozet: 3 son x (kazanılmış, kilitli) çizildi", badges.size() == 6 and badges.all(func(b: EndingBadge) -> bool: return b.is_inside_tree()))
	check("rozet: her son kendi renginde", EndingBadge.COLORS.size() == 3 and EndingBadge.COLORS["wings"] != EndingBadge.COLORS["fall"])
	for b in badges:
		b.queue_free()

	# --- Ana menü: sağ üstte rozetler
	gm.unlock_ending("wings")
	gm.unlock_ending("fall")
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait_scene("res://scenes/ui/main_menu.tscn")
	await frames(20)
	var menu := current_scene
	var mb: Array = menu._badges
	check("menü: üç rozet yeri var", mb.size() == 3, mb.size())
	check("menü: kazanılanlar renkli, kazanılmayan '?'", mb.size() == 3 and mb[0].earned and not mb[1].earned and mb[2].earned,
			mb.map(func(b: EndingBadge) -> bool: return b.earned))
	var mtexts := []
	for l in menu.find_children("*", "Label", true, false):
		mtexts.append((l as Label).text)
	check("menü: 'Endings 2 / 3' ve adlar yazıyor", "Endings  2 / 3" in mtexts and "Wings" in mtexts and "The Fall" in mtexts and "???" in mtexts, mtexts)
	check("menü: rozet ipucunda adı var, gizli sonun adı yok", "Wings" in mb[0].tooltip_text and not ("Betrayal" in mb[1].tooltip_text), mb[1].tooltip_text)
	gm.reset_profile()
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait_scene("res://scenes/ui/main_menu.tscn")
	await frames(10)
	check("menü: rozet yokken hepsi kilitli", current_scene._badges.all(func(b: EndingBadge) -> bool: return not b.earned))

	# --- Her sonun sahnesi: oyna, atla, kart, menü. Rozet verilir (ilk kez yeni, ikincisinde tekrar)
	flow.story = {"child": "helped", "climber": "helped", "spirit": "helped"}
	await _run_ending_skip("wings", true)
	check("son: wings rozeti kazanıldı (ilk kez)", gm.has_ending("wings"))
	flow.story = {"child": "helped", "climber": "skipped", "spirit": "skipped"}
	await _run_ending_skip("betrayal", true)
	check("son: betrayal rozeti kazanıldı", gm.has_ending("betrayal"))
	flow.story = {}
	await _run_ending_skip("fall", true)
	check("son: fall rozeti kazanıldı ve 'yine mi sen' işaretlendi", gm.has_ending("fall") and gm.profile["again"] == true)
	check("son: üç rozet tamam", gm.earned_endings() == ["wings", "betrayal", "fall"], gm.earned_endings())
	await _run_ending_skip("wings", true)
	check("son: aynı sonu tekrar bitirmek sayacı artırır, rozet yeni değil", int(gm.profile["endings"]["wings"]["count"]) == 2 and not flow.ending_is_new)

	# --- Debug ile oynatılan son rozet vermez
	gm.reset_profile()
	await _run_ending_skip("betrayal", false)
	check("debug: debug'dan oynatılan son rozet vermez", not gm.has_ending("betrayal") and not flow.ending_is_new)
	var dt := root.get_node("DebugTools")
	dt.unlock_badges(true)
	check("debug: 'Unlock all badges' hepsini açar", gm.earned_endings().size() == 3 and gm.profile["again"] == false)
	dt.unlock_badges(false)
	check("debug: 'Clear badges' hepsini siler", gm.earned_endings().is_empty())

	# --- Kötü sondan sonra yeni oyunda melek "yine mi sen?" der (bir kez)
	gm.unlock_ending("fall")
	await open_level(LEVELS[0], false)
	var angel_npc: Node = null
	for n in lv.find_children("*", "Area2D", true, false):
		if n.get("npc_id") == "fallen_angel":
			angel_npc = n
	check("son: 1. levelde düşen melek var", angel_npc != null)
	if angel_npc != null:
		var t1: Dictionary = lv._tree_for(angel_npc)
		check("son: kötü sondan sonra ilk cümle 'yine mi sen?'", t1["start"]["lines"][0][1] == StoryData.INTRO_AGAIN[1], t1["start"]["lines"][0])
		var t2: Dictionary = lv._tree_for(angel_npc)
		check("son: bu cümle bir kez söylenir", t2["start"]["lines"][0][1] == StoryData.INTRO["start"]["lines"][0][1], t2["start"]["lines"][0])
	gm.reset_profile()


## Tam oynanış (uzun: dakikalar sürer, bu yüzden sadece istenince: -- endings_full). Her son, diyaloglar ve
## zamanlama (QTE) otomatik geçilerek sonuna kadar oynatılır; sahne hatasız bitip karta ve menüye varmalı.
func _test_endings_full() -> void:
	for id in ["wings", "betrayal", "fall"]:
		gm.reset_profile()
		flow.story = {"child": "helped", "climber": "helped", "spirit": "helped"} if id == "wings" \
				else ({"child": "helped"} if id == "betrayal" else {})
		flow.play_ending(id, true)
		var frame := 0
		var reached_card := false
		while frame < 16000:
			frame += 1
			await process_frame
			var sc := current_scene
			if sc == null:
				continue
			if sc.get("_card_open") == true:
				reached_card = true
				if frame % 4 == 0 and sc.get("_card_t") != null and sc._card_t > 1.8:
					await key(KEY_SPACE)
				continue   # tuş sahneyi değiştirmiş olabilir: bu karede sc'ye bir daha dokunma
			var qn = sc.get("_qte_node")
			if qn != null and is_instance_valid(qn) and qn.active:
				var k: float = (qn._zone_x + 32.0 - 3.5) / (qn.BAR_W - 7.0)
				qn._t = (1.0 + clampf(k, 0.0, 1.0)) / (qn.SPEED * 2.0)
				if frame % 8 == 0:
					Input.action_press("interact")
			elif frame % 26 == 0:
				Input.action_press("interact")
			if frame % 26 == 2 or frame % 8 == 2:
				Input.action_release("interact")
			if reached_card and _scene_is("res://scenes/ui/main_menu.tscn"):
				break
		release_all()
		check("tam oynanış: %s sonu kartı ve ana menüye ulaştı" % id, reached_card and _scene_is("res://scenes/ui/main_menu.tscn"), frame)
		check("tam oynanış: %s rozeti verildi" % id, gm.has_ending(id))
	gm.reset_profile()


# =====================================================================
# Sprite yönü ve renk
# =====================================================================

## Şablondaki gözlerin başın ortasına göre kayması (+ sağa, - sola); göz yoksa NAN
func _eye_offset(rows: Array) -> float:
	for r: String in rows:
		var cols := []
		var first := -1
		var last := -1
		for j in r.length():
			if r[j] == "e":
				cols.append(j)
			if r[j] != ".":
				if first < 0:
					first = j
				last = j
		if cols.size() > 0:
			var sum := 0.0
			for c: int in cols:
				sum += c
			return sum / cols.size() - (first + last) / 2.0
	return NAN


## Bir sahnenin altındaki tüm piksel-art (assets/cutscenes) dosya adları
func _art_names(root_node: Node) -> Array:
	var out := []
	for n in root_node.find_children("*", "Sprite2D", true, false):
		var tex: Texture2D = (n as Sprite2D).texture
		if tex != null and tex.resource_path.begins_with("res://assets/cutscenes/"):
			out.append(tex.resource_path.get_file())
	return out


func _test_art() -> void:
	# Üretilen PNG'ler (tools/make_cutscene_art.gd): var, doğru boyutta, boş değil; arka planlar tamamen opak
	var sizes := {
		"forest_dusk.png": Vector2i(384, 216), "summit_night.png": Vector2i(384, 216), "heaven_sky.png": Vector2i(384, 216),
		"night_village.png": Vector2i(384, 216), "dawn_village.png": Vector2i(384, 216), "hell.png": Vector2i(384, 216),
		"cloud_floor_l.png": Vector2i(192, 48), "cloud_floor_r.png": Vector2i(192, 48),
		"gate_frame.png": Vector2i(128, 148), "gate_door.png": Vector2i(30, 80), "gate_level.png": Vector2i(80, 96),
		"light_step.png": Vector2i(22, 9), "feather_big.png": Vector2i(18, 38), "chain.png": Vector2i(8, 20),
	}
	var bad := []
	for file: String in sizes:
		var tex := load("res://assets/cutscenes/" + file) as Texture2D
		if tex == null or Vector2i(tex.get_size()) != sizes[file]:
			bad.append(file)
			continue
		var img := tex.get_image()
		var opaque := 0
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.99:
					opaque += 1
		var total := img.get_width() * img.get_height()
		var is_backdrop: bool = sizes[file] == Vector2i(384, 216)
		if opaque == 0 or (is_backdrop and opaque != total):
			bad.append("%s (opak %d/%d)" % [file, opaque, total])
	check("resim: 14 piksel-art dosyası var, doğru boyutta, arka planlar tam dolu", bad.is_empty(), bad)
	# Kapının çerçevesindeki boşluk 60 piksel geniş (sütunlar arası); iki kanat onu tam kapatır
	check("resim: iki kapı kanadı çerçevenin boşluğunu kapatır (2 x 30 = 60)", sizes["gate_door.png"].x * 2 == 60)

	# Ara sahneler arka planlarını bu resimlerden alır
	flow.saving_enabled = false
	flow.play_cutscene("forest_to_mountain", 0)
	await _wait_scene("res://scenes/cutscenes/cutscene.tscn")
	await frames(20)
	var n1 := _art_names(current_scene)
	check("ara sahne: orman -> dağ akşam resmini kullanır", "forest_dusk.png" in n1, n1)
	var bg1: Sprite2D = null
	for n in current_scene.find_children("*", "Sprite2D", true, false):
		if (n as Sprite2D).texture != null and (n as Sprite2D).texture.resource_path.ends_with("forest_dusk.png"):
			bg1 = n
	check("ara sahne: resim tam ekranı kaplar (384x216 x 3 = 1152x648), yakın komşu", bg1 != null and bg1.scale == Vector2(3, 3)
			and bg1.position == Vector2.ZERO and bg1.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
	flow.go_to_main_menu()
	await _wait_scene("res://scenes/ui/main_menu.tscn")
	flow.play_cutscene("mountain_to_clouds", 0)
	await _wait_scene("res://scenes/cutscenes/cutscene.tscn")
	var n2 := []
	for i in 900:
		n2 = _art_names(current_scene)
		if "light_step.png" in n2:
			break
		await frames(1)
	check("ara sahne: dağ -> bulutlar zirve gecesini ve ışık basamaklarını kullanır", "summit_night.png" in n2 and "light_step.png" in n2, n2)
	flow.go_to_main_menu()
	await _wait_scene("res://scenes/ui/main_menu.tscn")

	# 3. level: kapı bölgesinin üstünde piksel-art kapı var, küçük yazı yok
	await open_level(LEVELS[2], false)
	var gate: Node2D = lv.ent("Gate")
	var gate_sprite: Sprite2D = null
	for n in lv.find_children("*", "Sprite2D", true, false):
		if (n as Sprite2D).texture != null and (n as Sprite2D).texture.resource_path.ends_with("gate_level.png"):
			gate_sprite = n
	check("L3 kapı: piksel-art kapı resmi var", gate_sprite != null)
	if gate_sprite != null:
		var tex_size := gate_sprite.texture.get_size() * gate_sprite.scale
		check("L3 kapı: resim kapı bölgesini tam kaplar (%s)" % [gate.size], gate_sprite.position == gate.position and tex_size == gate.size,
				[gate_sprite.position, tex_size, gate.position, gate.size])
		check("L3 kapı: karoların üstünde ama oyuncunun arkasında (z)", gate_sprite.z_index > 0 and gate_sprite.z_index < lv.player.z_index, gate_sprite.z_index)
	check("L3 kapı: bölgenin kendi yazısı kaldırıldı", not gate.get("label_text"), gate.get("label_text"))


func _test_sprites() -> void:
	# Kodun tüm çevirmeleri (Player, Angel, NPC, Critter, cutscene) şablonların SAĞA baktığını varsayar.
	var humans := {
		"PLAYER_IDLE": PixelArt.PLAYER_IDLE, "PLAYER_WALK_1": PixelArt.PLAYER_WALK_1, "PLAYER_WALK_2": PixelArt.PLAYER_WALK_2,
		"PLAYER_WALK_3": PixelArt.PLAYER_WALK_3, "PLAYER_WALK_4": PixelArt.PLAYER_WALK_4, "PLAYER_JUMP": PixelArt.PLAYER_JUMP,
		"PLAYER_FALL": PixelArt.PLAYER_FALL, "MELEK": PixelArt.MELEK, "MELEK_2": PixelArt.MELEK_2, "NINE": PixelArt.NINE,
		"KESIS": PixelArt.KESIS, "COCUK": PixelArt.COCUK, "DAGCI": PixelArt.DAGCI, "SHEPHERD": PixelArt.SHEPHERD,
		"MILLER": PixelArt.MILLER, "FARMER": PixelArt.FARMER, "MINER": PixelArt.MINER,
	}
	var wrong := []
	for name: String in humans:
		var off := _eye_offset(humans[name])
		if is_nan(off) or off <= 0.0:
			wrong.append("%s (%s)" % [name, off])
	check("yön: tüm insan şablonları sağa bakar (gözler başın ortasının sağında)", wrong.is_empty(), wrong)
	# Hayvanlar zaten sağa bakıyor: gaga / kuzunun başı sağ tarafta
	check("yön: kuzu ve civciv sağa bakar (göz/gaga sağda)", _eye_offset(PixelArt.LAMB) > 0.0 and PixelArt.CHICK[2].ends_with("oo"), _eye_offset(PixelArt.LAMB))
	check("yön: kayma karesinde baş sağda (sağa kayarken)", _eye_offset(PixelArt.PLAYER_SLIDE) > 0.0)
	# Meleğin teni biraz koyu, bronz/ten rengi (açık pembemsi beyaz değil)
	var skin: Color = PixelArt.MELEK_PAL["s"]
	var shade: Color = PixelArt.MELEK_PAL["S"]
	check("melek: ten rengi koyulaştırıldı (bronz)", skin.v < 0.92 and skin.r - skin.b > 0.25 and skin.v < PixelArt.PLAYER_PAL["s"].v, skin)
	check("melek: gölge tonu ten renginden koyu", shade.v < skin.v, [skin, shade])
	# Taç ve fener, aynalanan şablona göre yerleşti: başın ve elin üstünde kalır (sprite dışına taşmaz)
	var rows: Array = PixelArt.MELEK
	var w := 0
	for r: String in rows:
		w = maxi(w, r.length())
	check("melek: taç (4. sütun, 7 geniş) ve fener (1. sütun, 3 geniş) şablonun içinde",
			4 + PixelArt.TAC[0].length() <= w and 1 + PixelArt.FENER[0].length() <= w, w)
