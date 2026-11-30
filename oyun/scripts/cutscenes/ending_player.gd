extends "res://scripts/cutscenes/cutscene_player.gd"
## SONLAR: Cennetin Kapısı'ndaki final ve üç son (docs/hikaye.md §7-8). GameFlow.play_ending() bu sahneyi açar;
## hangi sonun oynayacağını GameFlow.pending_cutscene söyler ("ending_wings" / "ending_betrayal" / "ending_fall").
## Cutscene'in tüm yardımcılarını (gökyüzü, piksel karakter, diyalog, bekleme...) kalıtır.
##
##   wings     3/3 yardım   kapı tamamen açılır, yardım edilenler belirir, meleğin kanatları döner, iki ışık uçar
##   betrayal  1-2/3 yardım kapı aralanır, melek ihanet eder: 3 turluk düello (zamanlama), melek düşer, kapı kapanır
##   fall      0/3 yardım   kapı hiç parlamaz, bulutlar açılır, ikisi cehenneme düşer
##
## Bitince (ya da Esc / Start ile atlanınca) bitiş kartı: sonun adı + rozet; sonra ana menü (rozet orada).
## Rozet, sahne başlarken GameFlow.play_ending() içinde verilir (atlansa da kaybolmaz).

const GATE_X := 830.0
const SMEAR_SHADER := preload("res://assets/shaders/fx_motion_smear.gdshader")
const GOLD := Color(0.96, 0.8, 0.42)
const GOLD_DARK := Color(0.78, 0.6, 0.26)
const CREAM := Color(0.98, 0.95, 0.85)
const CARD_BG := {
	"wings": Color(0.2, 0.14, 0.08),
	"betrayal": Color(0.22, 0.08, 0.11),
	"fall": Color(0.1, 0.06, 0.16),
}

var _gate: Node2D
var _door_l: Node2D
var _door_r: Node2D
var _glow: Polygon2D
var _floor: Array[Node2D] = []
var _sky_grad: Gradient
var _void: ColorRect
var _hp_pips: Array[Sprite2D] = []
var _qte_node: QTE
var _qte_done := false
var _atk_on := false
var _atk_running := false
var _card_layer: CanvasLayer
var _card_open := false
var _card_t := 0.0
var _leaving := false
var _white: ColorRect   ## _flash_white'ın bıraktığı beyaz örtü: yeni sahne bunun altından açılır


func _play(id: String) -> void:
	match id:
		"ending_wings":
			await _ending_wings()
		"ending_betrayal":
			await _ending_betrayal()
		"ending_fall":
			await _ending_fall()
	_finish()


func _process(delta: float) -> void:
	if _card_open:
		_card_t += delta


# =====================================================================
# 1) İYİ SON: Kanatlar
# =====================================================================

func _ending_wings() -> void:
	var a := await _gate_arrival(false)
	if _done:
		return
	var pl: Node2D = a[0]
	var an: Node2D = a[1]
	var good: Array = StoryData.ENDING_GOOD
	await _say([good[0]])                      # "The Gate opens. All the way."
	if _done:
		return
	await _open_gate(1.0, 2.4)
	if _done:
		return
	# Yardım edilenler kapının önünde belirir (çocuk, dağcı, ruh): hayal / anı gibi saydam
	var spots := {"child": 590.0, "climber": 650.0, "spirit": 710.0}
	var ghosts := []
	for id: String in spots:
		if _story.get(id, "") == "helped":
			ghosts.append(_memory(id, Vector2(spots[id], GROUND_Y + 10)))
	await _wait(1.4)
	if _done:
		return
	await _say(StoryData.GOOD_MEMORIES)
	if _done:
		return
	await _say(good.slice(1))                  # itiraf ve "Enter, Aurel."
	if _done:
		return
	# Kanatlar geri gelir
	await _grow_wings(an, Color(1.0, 0.95, 0.8))
	if _done:
		return
	await _say(StoryData.GOOD_WINGS)
	if _done:
		return
	# Melek oyuncuyu da yükseltir; ikisi kapının ışığına uçar
	var lift := create_tween().set_parallel()
	lift.tween_property(an, "position", an.position + Vector2(120, -230), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	lift.tween_property(pl, "position", pl.position + Vector2(40, -200), 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for g: Node2D in ghosts:
		lift.tween_property(g, "modulate:a", 0.0, 1.6)
	_stop_bob(pl)
	_stop_bob(an)
	await _wait_tween(lift)
	if _done:
		return
	await _say(StoryData.GOOD_FLIGHT)
	if _done:
		return
	await _flash_white(0.9)
	if _done:
		return
	await _night_village()


## Gece, köyün üstünde iki ışık yan yana uçar
func _night_village() -> void:
	_clear_stage()
	Sfx.music(Sfx.MUSIC_MENU)   # sakin kapanış müziği
	_gsky(Color(0.03, 0.04, 0.14), Color(0.17, 0.2, 0.4))
	_stars(110)
	var moon := _halo(Vector2(210, 120), Vector2(2.6, 2.6))
	moon.modulate = Color(0.8, 0.9, 1.0, 0.9)
	_hills(Color(0.05, 0.07, 0.17), 470.0, 40.0, 3)
	_hills(Color(0.03, 0.05, 0.12), 520.0, 30.0, 8)
	for hx in [90, 230, 380, 560, 700, 880, 1020]:
		_house(float(hx) + randf_range(-10.0, 10.0), 532.0, randf_range(60.0, 90.0), randf_range(40.0, 60.0))
	_ground(Color(0.03, 0.04, 0.1))
	await _reveal(1.4)
	if _done:
		return
	var orb1 := _orb(Color(1.0, 0.9, 0.55))
	var orb2 := _orb(Color(0.75, 0.9, 1.0))
	var last_trail := [0.0]
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var x := lerpf(-80.0, W + 80.0, t)
		orb1.position = Vector2(x, 250.0 + sin(t * TAU * 1.4) * 60.0)
		orb2.position = Vector2(x - 78.0, 268.0 + sin(t * TAU * 1.4 + 0.8) * 60.0)
		last_trail[0] += 1.0
		if last_trail[0] >= 3.0:
			last_trail[0] = 0.0
			_trail_spark(orb1.position, Color(1.0, 0.9, 0.55))
			_trail_spark(orb2.position, Color(0.75, 0.9, 1.0)), 0.0, 1.0, 9.0)
	await _wait_tween(tw)
	if _done:
		return
	_caption.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	await _show_caption("Wings")


# =====================================================================
# 2) ORTA SON: İhanet
# =====================================================================

func _ending_betrayal() -> void:
	var a := await _gate_arrival(false)
	if _done:
		return
	var pl: Node2D = a[0]
	var an: Node2D = a[1]
	var normal: Array = StoryData.ENDING_NORMAL
	await _say([normal[0]])                    # "Your heart is... half pure."
	if _done:
		return
	await _open_gate(0.22, 1.4)                # kapı sadece aralanır: tek kişilik ışık yolu
	_light_road()
	await _wait(0.5)
	if _done:
		return
	await _say(normal.slice(1))                # melek gerçeği söyler
	if _done:
		return
	# Melek bir adım öne çıkar, ödünç verdiği tüyleri geri alır
	_stop_bob(pl)
	_stop_bob(an)
	var step := create_tween()
	step.tween_property(an, "position:x", pl.position.x + 190.0, 0.8).set_trans(Tween.TRANS_SINE)
	await _wait_tween(step)
	if _done:
		return
	await _say([StoryData.NORMAL_TAKE[0]])
	if _done:
		return
	await _take_feathers(pl, an)
	if _done:
		return
	await _grow_wings(an, Color(1.0, 0.72, 0.62))
	if _done:
		return
	await _say([StoryData.NORMAL_TAKE[1]])
	if _done:
		return
	await _duel(pl, an)
	if _done:
		return
	await _say(StoryData.NORMAL_DEFEAT)
	if _done:
		return
	# Melek bulutlardan düşer (oyunun açılışındaki gibi), kapı kapanır
	await _angel_falls(an)
	if _done:
		return
	await _close_gate()
	if _done:
		return
	await _wait(0.6)
	if _done:
		return
	await _walk_down_light_stairs(pl)
	if _done:
		return
	await _dawn_feather()


## Düello: üç tur (tüy yağmuru, hamle, yere çakılma). Her turda zamanlama (QTE) ve karşı saldırı
func _duel(pl: Node2D, an: Node2D) -> void:
	_qte_node = QTE.new()
	add_child(_qte_node)
	_make_pips(an)
	var home := an.position
	var rounds: Array = StoryData.NORMAL_ROUNDS
	var pl_home := pl.position
	for i in rounds.size():
		var r: Dictionary = rounds[i]
		await _say(r["intro"])
		if _done:
			return
		var kind: String = ["rain", "dash", "slam"][i]
		_attack_loop(kind, pl, an, home)
		await _wait(0.9)
		await _qte(r["qte"], 2)
		if _done:
			return
		await _counter(pl, an, home, pl_home)
		if _done:
			return
		_lose_pip()
		if not (r["hit"] as Array).is_empty():
			await _say(r["hit"])
			if _done:
				return
	if is_instance_valid(_qte_node):
		_qte_node.queue_free()


func _qte(title: String, hits: int) -> void:
	_qte_done = false
	_qte_node.start(title, hits, func() -> void: _qte_done = true)
	while not _qte_done and not _done:
		await get_tree().process_frame


## Meleğin saldırısı QTE bitene kadar tekrarlanır
func _attack_loop(kind: String, pl: Node2D, an: Node2D, home: Vector2) -> void:
	_atk_on = true
	_atk_running = true
	while _atk_on and not _done:
		match kind:
			"rain":
				await _rain_wave()
			"dash":
				await _dash_pass(an, home)
			"slam":
				await _slam(pl, an, home)
		await _wait(0.25)
	_atk_running = false


func _rain_wave() -> void:
	var xs := []
	var shadows := []
	for i in 7:
		var x := randf_range(110.0, W - 110.0)
		xs.append(x)
		var sh := Polygon2D.new()
		sh.polygon = _ellipse(Vector2(x, GROUND_Y + 26.0), 30.0, 8.0)
		sh.color = Color(0.15, 0.08, 0.18, 0.0)
		sh.z_index = 2
		add_child(sh)
		shadows.append(sh)
		create_tween().tween_property(sh, "color:a", 0.5, 0.6)
	await _wait(0.75)
	for x: float in xs:
		if _done:
			return
		var f := Sprite2D.new()
		f.texture = Fx.feather()
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.scale = Vector2.ONE * 4.5
		f.position = Vector2(x, -30.0)
		f.rotation = randf_range(-0.35, 0.35)
		f.z_index = 5
		add_child(f)
		var tw := create_tween()
		tw.tween_property(f, "position:y", GROUND_Y + 22.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			Sfx.play("land")
			Fx.ring(self, Vector2(x, GROUND_Y + 24.0), Color(1.0, 0.9, 0.6), 80.0, 0.35, 0.3, 0.2, 4)
			f.queue_free())
		await _wait(0.07)
	await _wait(0.6)
	for sh: Polygon2D in shadows:
		sh.queue_free()


func _dash_pass(an: Node2D, home: Vector2) -> void:
	# Hazırlık: kırmızı parlama
	var spr := an.get_node("Sprite") as Sprite2D
	var warn := create_tween()
	warn.tween_property(spr, "modulate", Color(1.5, 0.7, 0.6), 0.25)
	warn.tween_property(spr, "modulate", Color.WHITE, 0.2)
	await _wait(0.55)
	if _done:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SMEAR_SHADER
	mat.set_shader_parameter("margin_px", 30.0)
	mat.set_shader_parameter("max_length_px", 34.0)
	mat.set_shader_parameter("length_scale", 0.06)
	Sfx.play("dash")
	mat.set_shader_parameter("velocity", Vector2(-760.0, 0.0))
	mat.set_shader_parameter("smear_tint", Color(1.0, 0.85, 0.7))
	spr.material = mat
	var out := create_tween()
	out.tween_property(an, "position:x", 150.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait_tween(out)
	Fx.ring(self, Vector2(150.0, GROUND_Y + 10.0), Color(1.0, 0.85, 0.6), 160.0, 0.35, 0.3, 0.2, 4)
	mat.set_shader_parameter("velocity", Vector2(760.0, 0.0))
	await _wait(0.3)
	var back := create_tween()
	back.tween_property(an, "position:x", home.x, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait_tween(back)
	spr.material = null


func _slam(pl: Node2D, an: Node2D, home: Vector2) -> void:
	var target_x := clampf(pl.position.x + 150.0, 200.0, W - 200.0)
	var up := create_tween()
	up.tween_property(an, "position", Vector2(target_x, 190.0), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait_tween(up)
	if _done:
		return
	var sh := Polygon2D.new()
	sh.polygon = _ellipse(Vector2(target_x, GROUND_Y + 26.0), 44.0, 10.0)
	sh.color = Color(0.15, 0.08, 0.18, 0.0)
	sh.z_index = 2
	add_child(sh)
	create_tween().tween_property(sh, "color:a", 0.55, 0.7)
	await _wait(0.8)
	if _done:
		return
	var down := create_tween()
	down.tween_property(an, "position:y", home.y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait_tween(down)
	sh.queue_free()
	var at := Vector2(target_x, GROUND_Y + 24.0)
	Sfx.play("pound")
	Fx.ring(self, at, Color(1.0, 0.6, 0.4), 520.0, 0.7, 0.26, 0.22, 4, 1.3)
	Fx.ring(self, at, Color(1.0, 0.95, 0.8), 300.0, 0.45, 0.26, 0.2, 4)
	_shake(9.0, 0.4)
	await _wait(0.8)
	var back := create_tween()
	back.tween_property(an, "position", home, 0.5).set_trans(Tween.TRANS_SINE)
	await _wait_tween(back)


## Doğru zamanlamadan sonra: oyuncu saldırının üstünden atlayıp meleğe karşılık verir
func _counter(pl: Node2D, an: Node2D, home: Vector2, pl_home: Vector2) -> void:
	_atk_on = false
	var guard := 0
	while _atk_running and guard < 240 and not _done:
		guard += 1
		await get_tree().process_frame
	(an.get_node("Sprite") as Sprite2D).material = null
	if an.position.distance_to(home) > 4.0:
		var back := create_tween()
		back.tween_property(an, "position", home, 0.25)
		await _wait_tween(back)
	if _done:
		return
	await _hop(pl, Vector2(home.x - 80.0, pl_home.y), 130.0, 0.5)
	if _done:
		return
	# Vuruş: parlama, halka, sarsıntı ve geri savrulma
	var hit_at := an.position + Vector2(0, -34)
	var h := _halo(hit_at, Vector2(2.2, 2.2))
	create_tween().tween_property(h, "modulate:a", 0.0, 0.4)
	Sfx.play("smash")
	Fx.ring(self, hit_at, Color(1.0, 0.95, 0.8), 190.0, 0.4, 1.0, 0.2, 6)
	_shake(8.0, 0.3)
	var spr := an.get_node("Sprite") as Sprite2D
	var kb := create_tween().set_parallel()
	kb.tween_property(an, "position:x", home.x + 50.0, 0.18)
	kb.tween_property(spr, "modulate", Color(2.0, 2.0, 2.0), 0.06)
	kb.chain().tween_property(spr, "modulate", Color.WHITE, 0.2)
	await _hop(pl, pl_home, 70.0, 0.45)
	var settle := create_tween()
	settle.tween_property(an, "position", home, 0.25)
	await _wait_tween(settle)


## Meleğin canı: başının üstünde üç tüy
func _make_pips(an: Node2D) -> void:
	_hp_pips.clear()
	for i in 3:
		var p := Sprite2D.new()
		p.texture = Fx.feather()
		p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.position = Vector2((i - 1) * 18.0, -88.0)
		p.scale = Vector2.ONE * 1.4
		p.rotation = (i - 1) * 0.25
		an.add_child(p)
		_hp_pips.append(p)


func _lose_pip() -> void:
	for i in range(_hp_pips.size() - 1, -1, -1):
		var p := _hp_pips[i]
		if is_instance_valid(p) and p.modulate.a > 0.5:
			Sfx.play("hurt")
			var tw := p.create_tween().set_parallel()
			tw.tween_property(p, "modulate:a", 0.0, 0.5)
			tw.tween_property(p, "position:y", p.position.y + 30.0, 0.5)
			return


## Oyuncudan meleğe uçan tüyler: yetenekler geri alınır
func _take_feathers(pl: Node2D, an: Node2D) -> void:
	var from := pl.position + Vector2(0, -50)
	var to := an.position + Vector2(0, -50)
	Fx.ring(self, from, Color(1.0, 0.9, 0.55), 140.0, 0.5, 1.0, 0.2, 6)
	for i in 5:
		var f := Sprite2D.new()
		f.texture = Fx.feather()
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.scale = Vector2.ONE * 4.0
		f.position = from
		f.z_index = 6
		add_child(f)
		Sfx.play("pickup")
		var mid := from.lerp(to, 0.5) + Vector2(0, -90 - i * 14)
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			f.position = from.lerp(mid, t) .lerp(mid.lerp(to, t), t)
			f.rotation = t * 5.0, 0.0, 1.0, 0.9 + i * 0.08)
		tw.tween_callback(f.queue_free)
		await _wait(0.12)
	await _wait(1.0)
	_flash(to, Color(1.0, 0.9, 0.6, 0.9), 2.4)


# =====================================================================
# 3) KÖTÜ SON: Düşüş
# =====================================================================

func _ending_fall() -> void:
	var a := await _gate_arrival(true)
	if _done:
		return
	var pl: Node2D = a[0]
	var an: Node2D = a[1]
	var bad: Array = StoryData.ENDING_BAD
	await _say([bad[0]])                       # "You never stopped."
	if _done:
		return
	# Kapı hiç parlamaz: bulutlar kararır
	var dark := create_tween().set_parallel()
	for n: Node2D in _floor:
		dark.tween_property(n, "modulate", Color(0.55, 0.5, 0.62), 1.4)
	dark.tween_property(_glow, "modulate:a", 0.0, 0.5)
	await _wait_tween(dark)
	if _done:
		return
	await _say(bad.slice(1))
	if _done:
		return
	# Bulutlar ortadan açılır; ikisi aşağı düşer
	_stop_bob(pl)
	_stop_bob(an)
	var g := _sky_grad
	var split := create_tween().set_parallel()
	split.tween_property(_floor[0], "position:x", -W / 2.0 - 80.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	split.tween_property(_floor[1], "position:x", W / 2.0 + 80.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_shake(6.0, 0.8)
	Sfx.play("pound")
	await _wait(0.6)
	var fall := create_tween().set_parallel()
	fall.tween_property(pl, "position:y", H + 260.0, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(an, "position:y", H + 340.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(pl, "rotation", 2.4, 1.7)
	fall.tween_property(an, "rotation", -2.9, 1.8)
	var streaks := _fall_streaks()
	_tint_sky(g, Color(0.45, 0.08, 0.06), Color(0.95, 0.32, 0.1), 1.2)
	await _wait_tween(fall)
	if _done:
		return
	_tint_sky(g, Color(0.02, 0.0, 0.0), Color(0.12, 0.02, 0.02), 0.9)
	await _wait(0.8)
	streaks.emitting = false
	await _hell()


## Cehennem: kor, kül, zincirler. Melek son sözünü söyler.
func _hell() -> void:
	Sfx.stop_music()   # cehennemde müzik yok: sadece sessizlik
	_clear_stage()
	_gsky(Color(0.04, 0.0, 0.02), Color(0.42, 0.07, 0.04))
	var lava := _halo(Vector2(W / 2.0, H + 40.0), Vector2(16.0, 3.6))
	lava.modulate = Color(1.0, 0.45, 0.2, 0.55)
	_crags(Color(0.07, 0.02, 0.03), 430.0, 90.0, 5, -4)
	_crags(Color(0.11, 0.04, 0.04), 500.0, 70.0, 9, -3)
	for cx in [150.0, 520.0, 930.0]:
		_chain(cx)
	var ground := ColorRect.new()
	ground.position = Vector2(0, GROUND_Y + 40.0)
	ground.size = Vector2(W, H - GROUND_Y)
	ground.color = Color(0.09, 0.03, 0.04)
	ground.z_index = 1
	add_child(ground)
	_embers()
	_fade.modulate.a = 1.0
	var fin := create_tween()
	fin.tween_property(_fade, "modulate:a", 0.0, 1.0)
	await _wait_tween(fin)
	var pl := _actor("player", Vector2(470, -140), 1.6)
	var an := _actor("angel", Vector2(570, -230), 1.6)
	(an.get_node("Sprite") as Sprite2D).modulate = Color(0.85, 0.65, 0.65)
	var drop := create_tween().set_parallel()
	drop.tween_property(pl, "position:y", GROUND_Y + 36.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(an, "position:y", GROUND_Y + 30.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.65)
	Sfx.play("land", 4.0)
	Fx.ring(self, Vector2(470, GROUND_Y + 40.0), Color(1.0, 0.5, 0.3), 220.0, 0.6, 0.3, 0.2, 6)
	_shake(9.0, 0.4)
	await _wait(0.9)
	if _done:
		return
	await _say(StoryData.BAD_HELL)
	if _done:
		return
	await _wait(0.6)
	var out := create_tween()
	out.tween_property(_fade, "modulate:a", 1.0, 2.2)
	await _wait_tween(out)
	if _done:
		return
	_caption.add_theme_color_override("font_color", Color(1.0, 0.7, 0.6))
	await _show_caption("The Fall")


# =====================================================================
# Ortak sahne parçaları
# =====================================================================

## Kapı önü: gökyüzü, bulut zemini, kapı, bekçi; oyuncu ile melek gelir; Kapı Bekçisi konuşur
## dim: kötü son (kasvetli renkler, kapı ışıksız). Döner: [oyuncu, melek, bekçi]
func _gate_arrival(dim: bool) -> Array:
	if dim:
		_sky_grad = _gsky(Color(0.2, 0.2, 0.32), Color(0.5, 0.45, 0.55))
		_cloud_floor(Color(0.72, 0.68, 0.76))
	else:
		_sky_grad = _gsky(Color(0.55, 0.64, 0.92), Color(1.0, 0.9, 0.72))
		_rays()
		_cloud_floor(Color(1.0, 0.97, 0.94))
	_build_gate(0.0, 0.0 if dim else 0.3)
	if dim:
		_gate.modulate = Color(0.7, 0.68, 0.8)   # kapı hiç parlamaz
	var gk := _actor("gatekeeper", Vector2(GATE_X, GROUND_Y + 18.0), 2.1)
	var halo := _halo(gk.position + Vector2(0, -150), Vector2(2.6, 3.6))
	halo.modulate = Color(1.0, 0.95, 0.8, 0.35 if not dim else 0.12)
	var pl := _actor("player", Vector2(-60, GROUND_Y + 22.0), 1.6, true)
	var an := _actor("angel", Vector2(-150, GROUND_Y - 6.0), 1.6, true)
	await _fade_in()
	if _done:
		return [pl, an, gk]
	var walk := create_tween().set_parallel()
	walk.tween_property(pl, "position:x", 390.0, 3.4)
	walk.tween_property(an, "position:x", 300.0, 3.4)
	await _wait_tween(walk)
	_stop_bob(pl)
	_stop_bob(an)
	if _done:
		return [pl, an, gk]
	await _say(StoryData.GATE_OPENING)
	return [pl, an, gk]


## Gökyüzü gradyanı; renkleri sonradan değiştirilebilsin diye Gradient döner
func _gsky(top: Color, bottom: Color) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray([top, bottom])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 128
	var bg := TextureRect.new()
	bg.texture = tex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(W, H)
	bg.z_index = -10
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	return g


func _tint_sky(g: Gradient, top: Color, bottom: Color, dur: float) -> void:
	var t0 := g.colors[0]
	var b0 := g.colors[1]
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		g.colors = PackedColorArray([t0.lerp(top, k), b0.lerp(bottom, k)]), 0.0, 1.0, dur)


## Kapıdan yayılan yumuşak ışık huzmeleri (yavaş döner)
func _rays() -> void:
	var holder := Node2D.new()
	holder.position = Vector2(GATE_X, GROUND_Y - 250.0)
	holder.z_index = -9
	add_child(holder)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 7:
		var a := TAU * i / 7.0
		var beam := Polygon2D.new()
		beam.polygon = PackedVector2Array([Vector2.ZERO, Vector2(cos(a - 0.09), sin(a - 0.09)) * 1500.0, Vector2(cos(a + 0.09), sin(a + 0.09)) * 1500.0])
		beam.color = Color(1.0, 0.95, 0.75, 0.1)
		beam.material = add
		holder.add_child(beam)
	var tw := holder.create_tween().set_loops()
	tw.tween_property(holder, "rotation", TAU / 7.0, 18.0)
	tw.tween_callback(func() -> void: holder.rotation = 0.0)


func _cloud_floor(col: Color) -> void:
	_floor.clear()
	_void = ColorRect.new()
	_void.position = Vector2(0, GROUND_Y)
	_void.size = Vector2(W, H - GROUND_Y)
	_void.color = Color(0.28, 0.05, 0.08)
	_void.z_index = 0
	add_child(_void)
	for half in 2:
		var n := Node2D.new()
		n.z_index = 1
		var x0 := 0.0 if half == 0 else W / 2.0
		var body := ColorRect.new()
		body.position = Vector2(x0, GROUND_Y)
		body.size = Vector2(W / 2.0, H - GROUND_Y)
		body.color = col
		n.add_child(body)
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + half
		for i in 9:
			var puff := Polygon2D.new()
			puff.polygon = _circle(Vector2(x0 + (i + 0.5) * (W / 2.0 / 9.0), GROUND_Y + 4.0), rng.randf_range(24.0, 46.0))
			puff.color = col
			n.add_child(puff)
		add_child(n)
		_floor.append(n)


## Cennetin Kapısı: iki sütun, kemer ve iki kanatlı kapı (kanatlar dış kenardan menteşeli, açılınca daralır)
func _build_gate(open_frac: float, glow_alpha: float) -> void:
	_gate = Node2D.new()
	_gate.position = Vector2(GATE_X, GROUND_Y)
	add_child(_gate)
	_glow = Polygon2D.new()
	_glow.polygon = _rect(-146.0, -412.0, 292.0, 412.0)
	_glow.color = Color(1.0, 0.96, 0.8)
	_glow.z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.modulate.a = glow_alpha
	_gate.add_child(_glow)
	_door_l = _make_door(-146.0, 1.0)
	_door_r = _make_door(146.0, -1.0)
	_set_doors(open_frac)
	for sx in [-1.0, 1.0]:
		var pillar := Polygon2D.new()
		pillar.polygon = _rect(sx * 168.0 - 24.0, -440.0, 48.0, 440.0)
		pillar.color = GOLD
		_gate.add_child(pillar)
		var stripe := Polygon2D.new()
		stripe.polygon = _rect(sx * 168.0 - 6.0, -430.0, 12.0, 420.0)
		stripe.color = Color(1.0, 0.92, 0.62)
		_gate.add_child(stripe)
		var cap := Polygon2D.new()
		cap.polygon = _rect(sx * 168.0 - 32.0, -454.0, 64.0, 18.0)
		cap.color = GOLD_DARK
		_gate.add_child(cap)
	var arch := PackedVector2Array()
	for i in 21:
		var a := PI - PI * i / 20.0
		arch.append(Vector2(cos(a) * 196.0, -440.0 - sin(a) * 118.0))
	for i in 21:
		var a2 := PI * i / 20.0
		arch.append(Vector2(cos(a2) * 150.0, -440.0 - sin(a2) * 84.0))
	var arch_poly := Polygon2D.new()
	arch_poly.polygon = arch
	arch_poly.color = GOLD
	_gate.add_child(arch_poly)
	var crown := Polygon2D.new()
	crown.polygon = Doodle.star_points(Vector2(0, -574.0), 20.0, 8.0, 5, -PI / 2.0)
	crown.color = Color(1.0, 0.95, 0.6)
	_gate.add_child(crown)


func _make_door(edge_x: float, dir: float) -> Node2D:
	var d := Node2D.new()
	d.position = Vector2(edge_x, 0)
	_gate.add_child(d)
	var panel := Polygon2D.new()
	panel.polygon = _rect(0.0, -412.0, dir * 146.0, 412.0)
	panel.color = CREAM
	d.add_child(panel)
	for k in 2:   # kabartma bölmeler
		var inset := Polygon2D.new()
		inset.polygon = _rect(dir * 16.0, -396.0 + k * 200.0, dir * 114.0, 176.0)
		inset.color = Color(0.93, 0.86, 0.68)
		d.add_child(inset)
		var rim := Polygon2D.new()
		rim.polygon = _rect(dir * 22.0, -390.0 + k * 200.0, dir * 102.0, 164.0)
		rim.color = Color(0.98, 0.93, 0.8)
		d.add_child(rim)
	var knob := Polygon2D.new()
	knob.polygon = _circle(Vector2(dir * 132.0, -200.0), 7.0)
	knob.color = GOLD_DARK
	d.add_child(knob)
	return d


func _set_doors(open_frac: float) -> void:
	var s := maxf(1.0 - open_frac, 0.04)
	_door_l.scale.x = s
	_door_r.scale.x = s


## Kapı kanatları frac kadar açılır (1 = sonuna kadar); ışık artar. Tam açılışta ışık sütunu patlar
func _open_gate(frac: float, dur: float) -> void:
	Sfx.play("door")
	var tw := create_tween().set_parallel()
	tw.tween_property(_door_l, "scale:x", maxf(1.0 - frac, 0.04), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_door_r, "scale:x", maxf(1.0 - frac, 0.04), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_glow, "modulate:a", clampf(0.35 + frac * 0.65, 0.0, 1.0), dur)
	_shake(4.0, dur)
	if frac >= 0.9:
		Sfx.play("portal")
		Sfx.music(Sfx.MUSIC_CLOUDS)   # cennet müziği: kapı tamamen açılınca
		Fx.pillar_burst(self, Vector2(GATE_X, GROUND_Y + 6.0), Color(1.0, 0.82, 0.4), Color(1.0, 0.98, 0.88), Vector2(560, 820), 3.2)
		Fx.ring(self, Vector2(GATE_X, GROUND_Y + 10.0), Color(1.0, 0.9, 0.55), 700.0, 1.4, 0.26, 0.2, 4)
	await _wait_tween(tw)


func _close_gate() -> void:
	Sfx.play("door")
	var tw := create_tween().set_parallel()
	tw.tween_property(_door_l, "scale:x", 1.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_door_r, "scale:x", 1.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_glow, "modulate:a", 0.0, 0.6)
	await _wait(0.45)
	Sfx.play("pound")
	_shake(12.0, 0.5)
	Fx.ring(self, Vector2(GATE_X, GROUND_Y + 12.0), Color(0.95, 0.9, 0.8), 600.0, 0.7, 0.26, 0.22, 4)
	await _wait_tween(tw)


## Aralık kapıdan çıkan tek kişilik ışık yolu
func _light_road() -> void:
	var road := Polygon2D.new()
	road.polygon = PackedVector2Array([Vector2(GATE_X - 34.0, GROUND_Y), Vector2(GATE_X + 34.0, GROUND_Y),
			Vector2(GATE_X + 150.0, H), Vector2(GATE_X - 150.0, H)])
	road.color = Color(1.0, 0.95, 0.7, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	road.material = add
	road.z_index = 2
	add_child(road)
	create_tween().tween_property(road, "color:a", 0.4, 0.8)


## Hayal gibi saydam, yavaşça beliren bir karakter (yardım edilenler)
func _memory(id: String, pos: Vector2) -> Node2D:
	var n := _actor(id, pos, 1.6)
	var h := _halo(pos + Vector2(0, -40), Vector2(1.5, 1.5))
	h.z_index = 2
	n.modulate.a = 0.0
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "modulate:a", 0.8, 1.2)
	tw.tween_property(h, "modulate:a", 0.0, 0.0)
	var tw2 := n.create_tween().set_loops()
	tw2.tween_property(n, "position:y", pos.y - 6.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw2.tween_property(n, "position:y", pos.y, 1.2).set_trans(Tween.TRANS_SINE)
	n.set_meta("halo", h)
	n.tree_exiting.connect(h.queue_free)
	return n


## Meleğin sırtında kanatlar açılır; melek yerden yükselir
func _grow_wings(an: Node2D, tint: Color) -> void:
	Sfx.play("unlock")
	var ws: Array[Sprite2D] = []
	for side: float in [-1.0, 1.0]:
		var w := Sprite2D.new()
		w.texture = Fx.wing()
		w.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		w.centered = false
		w.offset = -Fx.WING_ROOT
		w.position = Vector2(side * 2.0, -26.0)
		w.scale = Vector2.ZERO
		w.modulate = tint
		an.add_child(w)
		an.move_child(w, 0)   # gövdenin arkasında
		ws.append(w)
		var grow := w.create_tween()
		grow.tween_property(w, "scale", Vector2(-side * 2.1, 2.1), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		grow.tween_callback(func() -> void:
			var flap := w.create_tween().set_loops()
			flap.tween_property(w, "rotation", -side * 0.16, 0.55).set_trans(Tween.TRANS_SINE)
			flap.tween_property(w, "rotation", side * 0.06, 0.55).set_trans(Tween.TRANS_SINE))
	_flash(an.position + Vector2(0, -50), Color(1.0, 0.92, 0.6, 0.9), 2.4)
	Fx.ring(self, an.position + Vector2(0, -50), Color(1.0, 0.9, 0.55), 340.0, 0.9, 1.0, 0.18, 6)
	var rise := create_tween()
	rise.tween_property(an, "position:y", an.position.y - 34.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _wait(1.2)


func _walk_down_light_stairs(pl: Node2D) -> void:
	_caption.modulate.a = 0.0
	var steps := []
	for i in 7:
		var st := ColorRect.new()
		st.size = Vector2(62, 10)
		st.position = Vector2(pl.position.x - 80.0 - i * 54.0, GROUND_Y + 8.0 + i * 24.0)
		st.color = Color(1.35, 1.25, 0.85, 0.0)
		st.z_index = 2
		add_child(st)
		var halo := _halo(st.position + Vector2(31, 5), Vector2(1.2, 0.5))
		halo.modulate.a = 0.0
		steps.append(st)
		var t := create_tween().set_parallel()
		t.tween_property(st, "color:a", 1.0, 0.25)
		t.tween_property(halo, "modulate:a", 0.55, 0.25)
		await _wait(0.1)
		if _done:
			return
	await _wait(0.4)
	for i in steps.size():
		var top: Vector2 = (steps[i] as ColorRect).position + Vector2(31, 0)
		await _hop(pl, top, 20.0, 0.3)
		if _done:
			return
	await _flash_white(0.8)


## Melek düşer: tüyler saçılır, ışık gibi aşağı iner
func _angel_falls(an: Node2D) -> void:
	Sfx.play("die")
	var at := an.position + Vector2(0, -40)
	for i in 14:
		var f := Sprite2D.new()
		f.texture = Fx.feather()
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.scale = Vector2.ONE * 3.5
		f.position = at
		f.rotation = randf() * TAU
		f.z_index = 6
		add_child(f)
		var dest := at + Vector2(randf_range(-260.0, 260.0), randf_range(-160.0, 120.0))
		var tw := create_tween().set_parallel()
		tw.tween_property(f, "position", dest, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(f, "rotation", f.rotation + randf_range(-4.0, 4.0), 1.4)
		tw.tween_property(f, "modulate:a", 0.0, 1.4)
		tw.chain().tween_callback(f.queue_free)
	_shake(7.0, 0.4)
	await _wait(0.5)
	var last := [0.0]
	var tw2 := create_tween()
	var from := an.position
	var to := Vector2(from.x - 120.0, H + 160.0)
	tw2.tween_method(func(t: float) -> void:
		an.position = from.lerp(to, t * t)
		an.rotation = t * 2.6
		last[0] += 1.0
		if last[0] >= 2.0:
			last[0] = 0.0
			_trail_spark(an.position + Vector2(0, -30), Color(1.0, 0.9, 0.6)), 0.0, 1.0, 1.5)
	await _wait_tween(tw2)
	await _wait(0.5)


## Sabahın köyü: yerde tek bir tüy
func _dawn_feather() -> void:
	_clear_stage()
	_gsky(Color(0.42, 0.52, 0.78), Color(1.0, 0.86, 0.72))
	var sun := _halo(Vector2(W * 0.78, 400.0), Vector2(4.0, 4.0))
	sun.modulate = Color(1.0, 0.85, 0.55, 0.8)
	_hills(Color(0.55, 0.6, 0.75), 450.0, 36.0, 2)
	_hills(Color(0.4, 0.5, 0.55), 495.0, 26.0, 6)
	for hx in [120, 300, 470, 780, 950]:
		_house(float(hx), 520.0, randf_range(64.0, 92.0), randf_range(44.0, 62.0), true)
	_ground(Color(0.45, 0.58, 0.4))
	var f := Sprite2D.new()
	f.texture = Fx.feather()
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	f.scale = Vector2.ONE * 10.0
	f.position = Vector2(W * 0.45, GROUND_Y + 80.0)
	f.rotation = 1.25
	f.z_index = 4
	add_child(f)
	var sway := f.create_tween().set_loops()
	sway.tween_property(f, "rotation", 1.3, 2.0).set_trans(Tween.TRANS_SINE)
	sway.tween_property(f, "rotation", 1.2, 2.0).set_trans(Tween.TRANS_SINE)
	var glint := CPUParticles2D.new()
	glint.texture = Fx.spark()
	glint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glint.local_coords = true
	glint.position = f.position
	glint.amount = 8
	glint.lifetime = 1.8
	glint.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	glint.emission_sphere_radius = 50.0
	glint.gravity = Vector2(0, -12)
	glint.scale_amount_min = 2.0
	glint.scale_amount_max = 4.0
	glint.color = Color(1.0, 0.93, 0.6, 0.9)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glint.material = add
	glint.z_index = 5
	add_child(glint)
	await _reveal(1.6)
	await _wait(3.4)
	if _done:
		return
	_caption.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	await _show_caption("Betrayal")


# --- Küçük parçalar ---

## Piksel karakter (ayakları pos'ta). k: ölçek. bob: yürürken zıplar. Sprite'a "Sprite" adı verilir
func _actor(id: String, pos: Vector2, k := 1.5, bob := false) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	n.z_index = 3
	var lk: Array
	if id == "player":
		lk = [PixelArt.PLAYER_IDLE, PixelArt.PLAYER_PAL]
	else:
		lk = PixelArt.look(id)
	var s := PixelArt.sprite(lk[0], lk[1])
	s.name = "Sprite"
	n.add_child(s)
	n.scale = Vector2.ONE * k
	add_child(n)
	if bob:
		var tw := s.create_tween().set_loops()
		tw.tween_property(s, "position:y", -PixelArt.PIXEL, 0.2)
		tw.tween_property(s, "position:y", 0.0, 0.2)
		n.set_meta("bob", tw)
	return n


func _stop_bob(n: Node2D) -> void:
	var tw = n.get_meta("bob", null)
	if tw is Tween:
		(tw as Tween).kill()
	var s := n.get_node_or_null("Sprite") as Sprite2D
	if s:
		s.position.y = 0.0


func _orb(col: Color) -> Node2D:
	var n := Node2D.new()
	n.z_index = 5
	var h := _halo(Vector2.ZERO, Vector2(1.6, 1.6))
	h.modulate = col
	remove_child(h)
	n.add_child(h)
	var core := Polygon2D.new()
	core.polygon = _circle(Vector2.ZERO, 9.0)
	core.color = Color(1, 1, 1, 0.95)
	n.add_child(core)
	add_child(n)
	return n


func _trail_spark(pos: Vector2, col: Color) -> void:
	var h := _halo(pos, Vector2(0.5, 0.5))
	h.modulate = Color(col, 0.7)
	var tw := h.create_tween().set_parallel()
	tw.tween_property(h, "modulate:a", 0.0, 0.7)
	tw.tween_property(h, "scale", Vector2(0.15, 0.15), 0.7)
	tw.chain().tween_callback(h.queue_free)


func _flash(pos: Vector2, col: Color, scl: float) -> void:
	var h := _halo(pos, Vector2.ONE * scl)
	h.modulate = col
	h.z_index = 7
	var tw := h.create_tween().set_parallel()
	tw.tween_property(h, "modulate:a", 0.0, 0.8)
	tw.tween_property(h, "scale", Vector2.ONE * scl * 1.6, 0.8)
	tw.chain().tween_callback(h.queue_free)


func _flash_white(dur: float) -> void:
	if is_instance_valid(_white):
		_white.queue_free()
	_white = ColorRect.new()
	_white.size = Vector2(W, H)
	_white.color = Color(1, 1, 1, 0)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_white)
	_layer.move_child(_white, 0)
	var tw := create_tween()
	tw.tween_property(_white, "color:a", 1.0, dur)
	await _wait_tween(tw)


## Yeni sahne hazır: beyaz örtü varsa onun altından, yoksa siyahtan açılır
func _reveal(dur: float) -> void:
	if is_instance_valid(_white):
		var tw := create_tween()
		tw.tween_property(_white, "color:a", 0.0, dur)
		await _wait_tween(tw)
		_white.queue_free()
		return
	_fade.modulate.a = 1.0
	var fin := create_tween()
	fin.tween_property(_fade, "modulate:a", 0.0, dur)
	await _wait_tween(fin)


func _shake(amount: float, dur: float) -> void:
	var settings := get_node_or_null("/root/SettingsManager")
	if settings and not settings.get_setting("screenshake"):
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(self, "position", Vector2(randf_range(-amount, amount), randf_range(-amount, amount)) * (1.0 - i / 6.0), dur / 6.0)
	tw.tween_property(self, "position", Vector2.ZERO, 0.05)


## Sahnedeki her şeyi sil (arayüz katmanları kalır): yeni bir mekâna geçerken
func _clear_stage() -> void:
	for c in get_children():
		if c is CanvasLayer:
			continue
		c.queue_free()
	position = Vector2.ZERO
	_hp_pips.clear()
	_floor.clear()


func _hills(col: Color, base_y: float, amp: float, seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var ph := rng.randf() * TAU
	var pts := PackedVector2Array()
	var x := -20.0
	while x <= W + 20.0:
		pts.append(Vector2(x, base_y - amp * (0.55 + 0.45 * sin(x * 0.006 + ph))))
		x += 24.0
	pts.append(Vector2(W + 20.0, H))
	pts.append(Vector2(-20.0, H))
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = col
	poly.z_index = -4
	add_child(poly)


func _house(x: float, base_y: float, w: float, h: float, day := false) -> void:
	var wall := Polygon2D.new()
	wall.polygon = _rect(x - w / 2.0, base_y - h, w, h)
	wall.color = Color(0.12, 0.13, 0.26) if not day else Color(0.55, 0.45, 0.42)
	wall.z_index = -2
	add_child(wall)
	var roof := Polygon2D.new()
	roof.polygon = PackedVector2Array([Vector2(x - w / 2.0 - 8.0, base_y - h), Vector2(x, base_y - h - h * 0.6), Vector2(x + w / 2.0 + 8.0, base_y - h)])
	roof.color = Color(0.08, 0.08, 0.18) if not day else Color(0.5, 0.28, 0.25)
	roof.z_index = -2
	add_child(roof)
	var win := Polygon2D.new()
	win.polygon = _rect(x - 7.0, base_y - h * 0.62, 14.0, 14.0)
	win.color = Color(1.0, 0.85, 0.45) if not day else Color(0.9, 0.9, 0.8)
	win.z_index = -1
	add_child(win)


## Cehennem kayalıkları (sivri, tohumdan)
func _crags(col: Color, base_y: float, amp: float, seed_val: int, z: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var pts := PackedVector2Array([Vector2(-20.0, H)])
	var x := -20.0
	while x <= W + 20.0:
		pts.append(Vector2(x, base_y - rng.randf_range(0.0, amp)))
		x += rng.randf_range(30.0, 70.0)
	pts.append(Vector2(W + 20.0, H))
	var poly := Polygon2D.new()
	poly.polygon = pts
	poly.color = col
	poly.z_index = z
	add_child(poly)


func _chain(x: float) -> void:
	var holder := Node2D.new()
	holder.position = Vector2(x, -10.0)
	holder.z_index = -2
	add_child(holder)
	for i in 14:
		var link := Polygon2D.new()
		link.polygon = _rect(-5.0, i * 24.0, 10.0, 18.0)
		link.color = Color(0.2, 0.15, 0.16) if i % 2 == 0 else Color(0.28, 0.2, 0.2)
		holder.add_child(link)
	var tw := holder.create_tween().set_loops()
	tw.tween_property(holder, "rotation", 0.04, 2.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(holder, "rotation", -0.04, 2.4).set_trans(Tween.TRANS_SINE)


func _embers() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var e := CPUParticles2D.new()
	e.texture = Fx.puff()
	e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	e.local_coords = true
	e.position = Vector2(W / 2.0, H + 10.0)
	e.amount = 70
	e.lifetime = 4.5
	e.preprocess = 4.0
	e.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	e.emission_rect_extents = Vector2(W / 2.0, 4.0)
	e.direction = Vector2.UP
	e.spread = 22.0
	e.initial_velocity_min = 40.0
	e.initial_velocity_max = 130.0
	e.scale_amount_min = 0.8
	e.scale_amount_max = 2.2
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.7, 0.3, 0.9), Color(1.0, 0.3, 0.1, 0.0)])
	e.color_ramp = g
	e.material = add
	e.z_index = 3
	add_child(e)
	var ash := CPUParticles2D.new()
	ash.texture = Fx.puff()
	ash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ash.local_coords = true
	ash.position = Vector2(W / 2.0, -10.0)
	ash.amount = 40
	ash.lifetime = 7.0
	ash.preprocess = 7.0
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ash.emission_rect_extents = Vector2(W / 2.0, 4.0)
	ash.direction = Vector2.DOWN
	ash.spread = 18.0
	ash.initial_velocity_min = 18.0
	ash.initial_velocity_max = 48.0
	ash.scale_amount_min = 0.5
	ash.scale_amount_max = 1.2
	ash.color = Color(0.7, 0.6, 0.6, 0.5)
	ash.z_index = 3
	add_child(ash)


## Düşerken ekran boyunca yukarı akan hız çizgileri
func _fall_streaks() -> CPUParticles2D:
	var s := CPUParticles2D.new()
	s.texture = Fx.streak()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.local_coords = true
	s.position = Vector2(W / 2.0, H + 20.0)
	s.amount = 40
	s.lifetime = 0.7
	s.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	s.emission_rect_extents = Vector2(W / 2.0, 6.0)
	s.direction = Vector2.UP
	s.spread = 3.0
	s.initial_velocity_min = 1000.0
	s.initial_velocity_max = 1700.0
	s.particle_flag_align_y = true
	s.scale_amount_min = 3.0
	s.scale_amount_max = 6.0
	s.color = Color(1.0, 0.85, 0.7, 0.55)
	s.z_index = 8
	add_child(s)
	return s


func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


func _circle(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _ellipse(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


# =====================================================================
# Bitiş kartı: sonun adı, rozet, devam
# =====================================================================

func _finish() -> void:
	if _done:
		return
	_done = true
	dialogue.stop()
	if is_instance_valid(_qte_node):
		_qte_node.queue_free()
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.6)
	await tw.finished
	_show_card()


func _show_card() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	var id: String = flow.ending_id if flow else "wings"
	var info: Dictionary = StoryData.ENDINGS.get(id, StoryData.ENDINGS["wings"])
	var is_new: bool = flow != null and flow.ending_is_new
	_card_layer = CanvasLayer.new()
	_card_layer.layer = 30
	add_child(_card_layer)
	var bg := ColorRect.new()
	bg.color = CARD_BG.get(id, Color(0.1, 0.08, 0.2))
	bg.size = Vector2(W, H)
	_card_layer.add_child(bg)
	var fx_root := Node2D.new()
	fx_root.position = Vector2(W / 2.0, 360.0)
	_card_layer.add_child(fx_root)

	var kind := UiKit.chalk(info["kind"], 26, UiKit.CORAL, 6)
	kind.position = Vector2(0, 70)
	kind.size = Vector2(W, 40)
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_layer.add_child(kind)
	var title := UiKit.chalk(info["name"], 92, Doodle.PAPER, 14)
	title.position = Vector2(0, 104)
	title.size = Vector2(W, 110)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_layer.add_child(title)
	var line := Control.new()
	line.position = Vector2(W / 2.0 - 160.0, 214.0)
	line.size = Vector2(320, 24)
	line.draw.connect(func() -> void:
		Doodle.stroke(line, Doodle.squiggle(Vector2(8, 12), Vector2(312, 12), 4.0, 26.0), Doodle.SUN, 5.0))
	_card_layer.add_child(line)

	var badge := EndingBadge.new()
	badge.ending = id
	badge.custom_minimum_size = Vector2(170, 190)
	badge.size = Vector2(170, 190)
	badge.position = Vector2(W / 2.0 - 85.0, 270.0)
	badge.pivot_offset = Vector2(85, 85)
	badge.scale = Vector2.ZERO
	_card_layer.add_child(badge)
	var status := UiKit.chalk("Badge earned!" if is_new else "Badge already in your collection", 28,
			UiKit.CORAL if is_new else UiKit.CHALK_DIM, 7)
	status.position = Vector2(0, 470)
	status.size = Vector2(W, 40)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.modulate.a = 0.0
	_card_layer.add_child(status)
	var quote := UiKit.chalk("\"%s\"" % info["line"], 24, UiKit.CHALK, 6)
	quote.position = Vector2(0, 520)
	quote.size = Vector2(W, 36)
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote.modulate.a = 0.0
	_card_layer.add_child(quote)
	var prompt := UiKit.chalk("Press any key to continue", 20, UiKit.CHALK_DIM, 6)
	prompt.position = Vector2(0, H - 54.0)
	prompt.size = Vector2(W, 30)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.modulate.a = 0.0
	_card_layer.add_child(prompt)

	var pop := create_tween()
	pop.tween_interval(0.6)
	pop.tween_property(badge, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_callback(func() -> void:
		var col: Color = EndingBadge.COLORS.get(id, Doodle.SUN)
		Sfx.play("checkpoint" if is_new else "ui_select")
		Fx.ring(fx_root, Vector2(0, 0), col, 420.0, 0.9, 1.0, 0.16, 1)
		Fx.ring(fx_root, Vector2(0, 0), Color(1, 1, 1), 260.0, 0.7, 1.0, 0.16, 1, 0.8))
	pop.tween_property(status, "modulate:a", 1.0, 0.5)
	pop.tween_property(quote, "modulate:a", 1.0, 0.5)
	pop.tween_interval(0.6)
	pop.tween_property(prompt, "modulate:a", 1.0, 0.5)
	_card_open = true
	_card_t = 0.0


func _input(event: InputEvent) -> void:
	if not _card_open or _leaving or _card_t < 1.6:
		return
	var press := false
	if event is InputEventKey:
		press = event.pressed and not event.echo
	elif event is InputEventJoypadButton or event is InputEventMouseButton:
		press = event.pressed
	if press:
		get_viewport().set_input_as_handled()
		_leave()


func _leave() -> void:
	_leaving = true
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		flow.finish_ending()
