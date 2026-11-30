@tool
class_name Level
extends Node2D
## Bütün levellerin ortak tabanı. Level sahnesi (scenes/levels/*.tscn) bu betikten türeyen bir
## betikle açılır; şunları kendisi kurar: oyuncu, melek, kamera (level sınırlarıyla), diyalog kutusu,
## QTE, HUD, pause menüsü, quest kaydı, ışık topu sayacı ve level çıkışı.
##
## Sahnede beklenen düğümler:
##   Ground (TileMapLayer)   katı zemin           OneWay (TileMapLayer)  tek yönlü platformlar
##   Spawn (Marker2D)        oyuncunun başladığı yer
##   Entities (Node2D)       NPC'ler, eşyalar, bulmaca parçaları (adlarıyla bulunur)
##   Entities/Exit           (trigger_zone) varınca level tamamlanır (yoksa level kendisi karar verir)
##   Route (Node2D)          test botunun izlediği rota noktaları (P00, P01...; bkz. tests/levels_test.gd)
## Türeyen betikler _setup() ve _start() içinde kendi questlerini kurar.
##
## Level sahneleri editörde düzenlenir (kaynak sahnedir; bkz. docs/level-duzenleme.md).
## Editörde bu betik oyun mantığı çalıştırmaz; sadece sınırları, gökyüzünü, doğma noktasını ve
## rotayı çizer (_draw).

const TILE := 48  ## 16 piksellik tile x 3 ölçek

@export var level_index := 1
@export var level_title := "":
	set(v):
		level_title = v
		queue_redraw()
@export var level_subtitle := ""
@export var bounds := Rect2i(0, 0, 100, 20):  ## Tile cinsinden level sınırları (kamera bunlarla sınırlanır)
	set(v):
		bounds = v
		queue_redraw()
@export var sky_top := Color(0.3, 0.45, 0.55):
	set(v):
		sky_top = v
		queue_redraw()
@export var sky_bottom := Color(0.6, 0.75, 0.7):
	set(v):
		sky_bottom = v
		queue_redraw()
## Arka plan manzarası (katmanlı paralaks; bkz. effects/parallax_backdrop.gd)
@export_enum("none", "forest", "mountain", "clouds") var backdrop := "none"
## Orman manzarasının oturduğu zemin satırı (tile). Diğerlerinde kullanılmaz
@export var backdrop_horizon_row := 18

var player: Player
var angel: Node2D
var cam: Camera2D
var dialogue: DialogueBox
var qte: QTE
var hud: LevelHud
var quests: QuestLog
var unlock_popup: UnlockPopup
var hints: TutorialHints
var light_got := 0.0
var light_total := 0.0
var finished := false
var _taken_orbs := {}    ## Toplanan (sahnede duran) ışık topları: kayıt için

const PlayerScene := preload("res://scenes/player.tscn")
const Angel := preload("res://scripts/angel.gd")
const PauseMenuScene := preload("res://scenes/ui/pause_menu.tscn")


## Bölüm müziği (boşsa müzik durur). Şimdilik tek parça var: Melek Forest.
@export_file("*.ogg") var music := "res://assets/audio/music/melek_forest.ogg"


func _ready() -> void:
	if Engine.is_editor_hint():
		_editor_ready()
		return
	GameInput.setup()
	add_to_group("level")
	if music != "":
		Sfx.music(music)
	else:
		Sfx.stop_music()
	_make_backdrop()
	if has_node("OneWay"):
		get_node("OneWay").add_to_group("one_way")

	player = PlayerScene.instantiate()
	player.position = get_node("Spawn").position if has_node("Spawn") else Vector2(200, 600)
	player.z_index = 10
	add_child(player)
	player.fall_limit = (bounds.end.y + 8) * TILE
	player.respawned.connect(_on_respawned)
	# Yetenekler: bu oturumda bulunan tüyler + bu levelin başında olması gerekenler
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		player.set_abilities(flow.ensure_level_abilities(level_index))
		# Level sahnesi doğrudan çalıştırıldı (editörde F6): kayıt yazma, gerçek kayıt bozulmasın
		if flow.current_level != level_index:
			flow.saving_enabled = false

	cam = Camera2D.new()
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.limit_left = bounds.position.x * TILE
	cam.limit_top = bounds.position.y * TILE
	cam.limit_right = bounds.end.x * TILE
	cam.limit_bottom = bounds.end.y * TILE
	player.add_child(cam)
	cam.make_current()
	if backdrop != "none":
		var bd := ParallaxBackdrop.new()
		add_child(bd)
		bd.setup(cam, backdrop, Rect2(Vector2(bounds.position * TILE), Vector2(bounds.size * TILE)), backdrop_horizon_row * TILE)

	angel = Angel.new()
	angel.player = player
	add_child(angel)
	# Önceki levellerde kazanılan yardım ödülleri meleğin üstünde kalsın
	if story().get("child", "") == "helped":
		angel.add_accessory("crown", PixelArt.TAC, PixelArt.TAC_PAL, 3, 3)
	if story().get("climber", "") == "helped":
		angel.add_accessory("lantern", PixelArt.FENER, PixelArt.FENER_PAL, 10, 11)

	dialogue = DialogueBox.new()
	dialogue.player = player
	add_child(dialogue)
	qte = QTE.new()
	qte.player = player
	add_child(qte)
	quests = QuestLog.new()
	add_child(quests)
	hud = LevelHud.new()
	add_child(hud)
	hud.bind(quests)
	hud.set_player(player)
	hints = TutorialHints.new()
	add_child(hints)
	hints.bind(player)
	unlock_popup = UnlockPopup.new()
	add_child(unlock_popup)
	_add_pause_menu()

	# Yetenek tüyleri: yeteneği zaten açık olanlar (ör. debug ile gelindiyse) görünmesin
	for f in get_tree().get_nodes_in_group("feathers"):
		if not is_ancestor_of(f):
			continue
		if player.abilities.has(f.ability):
			f.queue_free()
		else:
			f.collected.connect(_on_feather)

	for orb in find_children("*", "Area2D", true, false):
		if orb.is_in_group("light_orbs") or orb.has_method("_fly_step"):
			light_total += orb.heal_amount
			orb.collected.connect(func(a: float) -> void:
				_taken_orbs[str(orb.name)] = true
				light_got += a
				hud.set_light(light_got, light_total))
	hud.set_light(light_got, light_total)

	var exit := ent("Exit")
	if exit:
		exit.entered.connect(func(b: Node2D) -> void:
			if b is Player:
				# Fizik geri çağrısının içindeyiz: sahne değişimi (gövdeleri siler) bir sonraki adıma kalsın
				_on_exit_reached.call_deferred())

	_setup()
	for cp in get_tree().get_nodes_in_group("checkpoints"):
		if is_ancestor_of(cp):
			cp.activated.connect(_on_checkpoint)
	await get_tree().process_frame
	if not is_inside_tree():
		return  # o arada sahne değiştiyse (ör. debug tuşuyla başka level'a geçildi)
	cam.reset_smoothing()
	var resume_data: Dictionary = flow.take_resume(level_index) if flow else {}
	if resume_data.is_empty():
		_start()
	else:
		_resume(resume_data)


# --- Türeyen levellerin dolduracağı yerler ---

## Questleri, NPC diyaloglarını, sinyalleri bağla (oyuncu ve arayüz hazır)
func _setup() -> void:
	pass


## Level başladığında (ör. açılış sahnesi, başlık)
func _start() -> void:
	hud.show_title(level_title, level_subtitle)
	_autosave()


## Çıkışa varınca; varsayılan: level tamamlanır
func _on_exit_reached() -> void:
	complete()


# --- Kaydetme ---

## Kontrol noktasına değildi: oyun kaydedilir
func _on_checkpoint(cp: Node) -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.save_checkpoint(self, str(cp.name)):
		hud.toast("Checkpoint saved")


## Sessiz kayıt (level başında, melekle tanışınca)
func _autosave() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		flow.save_checkpoint(self, "")


## Kayıttan devam: oyuncuyu kontrol noktasına koy, level durumunu geri yükle
func _resume(d: Dictionary) -> void:
	var cp_name: String = d.get("checkpoint", "")
	var cp := ent(cp_name) if cp_name != "" else null
	var pos := player.position
	if cp and cp.has_method("spawn_position"):
		pos = cp.spawn_position()
		get_tree().call_group("checkpoints", "deactivate")
		cp.set_active(true)
	elif has_node("Spawn"):
		pos = get_node("Spawn").position
	player.global_position = pos
	player.set_spawn(pos)
	player.items = (d.get("items", {}) as Dictionary).duplicate()
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	set_state(d.get("state", {}))
	if angel.visible:
		angel.snap_to_player()
	cam.reset_smoothing()
	hud.show_title(level_title, level_subtitle)
	hud.toast("Game loaded")


## Level durumu (kayıt için): questler, ışık, toplanan eşyalar, levela özel bayraklar
func get_state() -> Dictionary:
	var pickups: Array = []
	var used: Array = []
	var ents := get_node_or_null("Entities")
	for n in (ents.get_children() if ents else []):
		var sc: Script = n.get_script()
		if sc == null:
			continue
		var path := sc.resource_path
		if path.ends_with("/pickup.gd") and not n.visible:
			pickups.append(str(n.name))
		elif path.ends_with("/interactable.gd") and n.get("done") and n.get("one_shot") and _persist_interactable(n):
			used.append(str(n.name))
	return {"quests": quests.to_dict(), "light": light_got, "angel_light": angel.light,
			"orbs": _taken_orbs.keys(), "pickups": pickups, "used": used, "flags": _get_flags()}


func set_state(d: Dictionary) -> void:
	quests.from_dict(d.get("quests", {}))
	light_got = float(d.get("light", 0.0))
	angel.light = minf(float(d.get("angel_light", 0.0)), angel.max_light)
	hud.set_light(light_got, light_total)
	for nm: String in d.get("orbs", []):
		var o := ent(nm)
		if o:
			_taken_orbs[nm] = true
			o.queue_free()
	for nm: String in d.get("pickups", []):
		var p := ent(nm)
		if p:
			p.hide()
			p.set_deferred("monitoring", false)
	for nm: String in d.get("used", []):
		var n := ent(nm)
		if n:
			n.done = true
	_set_flags(d.get("flags", {}))
	_after_load()


## Türeyen levellerin kendi bayrakları (JSON a uygun değerler) ve yükleme sonrası görsel düzeltmeleri
func _get_flags() -> Dictionary:
	return {}


func _set_flags(_flags: Dictionary) -> void:
	pass


func _after_load() -> void:
	pass


## Kullanılmış etkileşimli nesne kayda girsin mi? (Bulmaca nesneleri level kendisi geri kurar: false)
func _persist_interactable(_n: Node) -> bool:
	return true


# --- Yardımcılar ---

## Entities altındaki (ya da herhangi bir yerdeki) düğümü adıyla bul
func ent(node_name: String) -> Node:
	var n := get_node_or_null("Entities/" + node_name)
	return n if n else find_child(node_name, true, false)


## Satırları söyle ve bitmesini bekle
func say(lines: Array) -> void:
	if lines.is_empty():
		return
	dialogue.play(lines)
	await dialogue.finished


func story() -> Dictionary:
	var flow := get_node_or_null("/root/GameFlow")
	return flow.story if flow else {}


## Quest ödülü: verilen yerde bir ışık topu belirir (toplanınca meleği iyileştirir)
func reward_orb(pos: Vector2, heal := 10.0) -> void:
	# Fizik sinyali içinden (ör. bölgeye girildi) çağrılabilir: yeni fizik alanı o an eklenemez,
	# bir sonraki kareye ertele
	_spawn_reward_orb.call_deferred(pos, heal)


func _spawn_reward_orb(pos: Vector2, heal: float) -> void:
	var o: Area2D = load("res://scripts/elements/light_orb.gd").new()
	o.heal_amount = heal
	o.radius = 14.0 if heal <= 10.0 else 20.0
	o.position = pos
	add_child(o)
	light_total += heal
	hud.set_light(light_got, light_total)
	o.collected.connect(func(a: float) -> void:
		light_got += a
		hud.set_light(light_got, light_total))


func _on_feather(f: Node) -> void:
	unlock_ability(f.ability)


## Tüy yeteneğini aç: yeni yetenek kartı, ardından meleğin sözü (docs/hikaye.md §2)
func unlock_ability(id: String) -> void:
	if player.abilities.has(id):
		return
	player.unlock(id)
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		flow.unlock_ability(id)
	player.input_locked = true
	await unlock_popup.show_ability(id)
	if not is_inside_tree():
		return
	var line: String = Abilities.info(id).get("line", "")
	if line != "" and angel.visible:
		await say([["ANGEL", line]])
	if is_inside_tree() and not DialogueBox.ui_busy(get_tree()):
		player.input_locked = false
	# Yeni yetenek: nasıl kullanıldığını bir kez göster, kullanınca tik çizilsin; ardından yetenekler ekranı kısayolu
	if is_inside_tree():
		hints.request(id)
		hints.request("abilities")


## Melek takip etmeye başlasın / bıraksın (açılışta melek henüz yanımızda değil)
func set_angel_following(on: bool) -> void:
	angel.visible = on
	angel.player = player if on else null
	if on:
		angel.add_to_group("angel")
		angel.snap_to_player()
	else:
		angel.remove_from_group("angel")  # ışık topları o zamana kadar oyuncuya uçsun


## Level'ı bitir: sonraki geçişe (cutscene + yükleme) geç
func complete() -> void:
	if finished:
		return
	finished = true
	player.input_locked = true
	_before_complete()
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		flow.complete_level(level_index)


## Level biterken son kontroller (ör. yardım edilmeyenleri kesinleştir)
func _before_complete() -> void:
	pass


func _on_respawned() -> void:
	get_tree().call_group("resettable", "reset")


func _add_pause_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	layer.add_child(PauseMenuScene.instantiate())


# --- Editör önizlemesi ---

func _editor_ready() -> void:
	set_process(false)
	set_physics_process(false)
	# Rota noktaları / doğma noktası sürüklenince çizim güncellensin (sahneye kaydedilmeyen zamanlayıcı)
	var t := Timer.new()
	t.wait_time = 0.25
	t.autostart = true
	t.timeout.connect(queue_redraw)
	add_child(t)
	queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var r := Rect2(Vector2(bounds.position * TILE), Vector2(bounds.size * TILE))
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
			Vector2(r.position.x, r.end.y)]), PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
	draw_rect(r, Color(1, 1, 1, 0.85), false, 4.0)
	EditorPreview.text(self, r.position + Vector2(10, 28),
			"%s   bounds %s (tiles) = camera limits" % [level_title, bounds], Color.WHITE, 20)
	var sp := get_node_or_null("Spawn") as Node2D
	if sp:
		var feet := to_local(sp.global_position) + Vector2(0, 24)
		var h := EditorPreview.look(self, "player", feet)
		EditorPreview.text(self, feet + Vector2(-22, -h - 8), "Spawn", Color(1.0, 0.75, 0.4))
	var route := get_node_or_null("Route")
	if route == null:
		return
	var prev := Vector2.INF
	var c := Color(0.45, 1.0, 0.6)
	for m in route.get_children():
		if not m is Node2D:
			continue
		var pos := to_local((m as Node2D).global_position)
		if prev != Vector2.INF:
			draw_dashed_line(prev, pos, Color(c, 0.7), 2.0, 10.0)
		draw_circle(pos, 6.0, c)
		var tech: String = m.get_meta("tech", "walk")
		EditorPreview.text(self, pos + Vector2(8, -8), str(m.name) if tech == "walk" else "%s %s" % [m.name, tech], c)
		prev = pos


## Gökyüzü: level sınırlarını kaplayan dikey renk geçişi
func _make_backdrop() -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([sky_top, sky_bottom])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	var bg := TextureRect.new()
	bg.texture = tex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.position = Vector2(bounds.position * TILE)
	bg.size = Vector2(bounds.size * TILE)
	bg.z_index = -50
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
