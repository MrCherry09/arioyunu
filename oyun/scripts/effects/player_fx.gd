class_name PlayerFX
extends Node2D
## Oyuncunun hareketlerinin görsel efektleri. Player._ready() bunu çocuk olarak ekler; oyuncunun
## `action_used` / `landed` sinyallerini ve bazı durum bilgilerini (süzülme, kayma, duvar...) dinler.
## Efektler dünyaya (level düğümüne) eklenir: oyuncu hareket etse de olduğu yerde kalırlar.
##
##   zıplama       toz + uzama          çift zıplama   kanat çırpma, altın halka, tüy ve kıvılcım yağmuru
##   süzülme       sırtta açılan kanatlar, hava çizgileri      yukarı akım   rüzgar sütunu + yükselen kıvılcımlar
##   dash          artıcı görüntüler (piksel piksel söner), hız çizgileri, smear, parlama, halka
##   kayma         toz izi + smear      duvar kayma    sürtünme tozu     duvar zıplama   toz yelpazesi
##   yere çakılma  kor izi + smear; çarpınca şok dalgası, toz, enkaz, kıvılcım, kamera sarsıntısı
##   iniş          hıza göre toz, sıkışma; aşağı inme   kıvılcım
##
## Shader'lar: fx_motion_smear (MIT), fx_pixel_dissolve (CC0), fx_light_pillar (MIT), fx_ring, fx_wind
## (bkz. assets/shaders/THIRD_PARTY.md). Hepsi ekranı okumaz: web'de de çalışır.

const FEET := Vector2(0, 24)          ## Ayak noktası (oyuncu orijinine göre)
const SHOULDER := Vector2(0, -7)      ## Kanatların çıktığı yer

const GOLD := Color(1.0, 0.84, 0.42)
const PALE := Color(1.0, 0.96, 0.82)
const DUST := Color(0.88, 0.82, 0.70)
const DEBRIS := Color(0.66, 0.56, 0.46)
const AIR := Color(0.66, 0.92, 1.0)
const EMBER := Color(1.0, 0.5, 0.3)
const LILAC := Color(0.82, 0.62, 1.0)

const SMEAR_SHADER := preload("res://assets/shaders/fx_motion_smear.gdshader")
const DISSOLVE_SHADER := preload("res://assets/shaders/fx_pixel_dissolve.gdshader")
const PILLAR_SHADER := preload("res://assets/shaders/fx_light_pillar.gdshader")

const AURA_SIZE := Vector2(120, 250)

var player: Player
var _world: Node

var _smear: ShaderMaterial
var _smear_on := false

var _wing_far: Sprite2D
var _wing_near: Sprite2D
var _wing_amount := 0.0      ## 0 kapalı .. 1 tam açık
var _wing_hold := 0.0        ## > 0: süzülmüyor olsak da kanat çırp (çift zıplama)
var _wing_t := 0.0

var _aura: ColorRect
var _aura_mat: ShaderMaterial
var _aura_on := false
var _aura_tween: Tween

var _wall_dust: CPUParticles2D
var _slide_dust: CPUParticles2D
var _glide_streaks: CPUParticles2D
var _pound_trail: CPUParticles2D
var _updraft_sparks: CPUParticles2D

var _run_t := 0.0
var _ghost_t := 0.0
var _squash_tween: Tween


func _ready() -> void:
	player = get_parent() as Player
	if player == null or player.get_parent() == null:
		return
	_world = player.get_parent()
	player.action_used.connect(_on_action)
	player.landed.connect(_on_landed)
	player.respawned.connect(_on_respawned)
	_build_persistent()


# =====================================================================
# Kalıcı düğümler (durum sürdükçe açılıp kapanır)
# =====================================================================

func _build_persistent() -> void:
	_smear = ShaderMaterial.new()
	_smear.shader = SMEAR_SHADER
	_smear.set_shader_parameter("length_scale", 0.06)
	_smear.set_shader_parameter("max_length_px", 26.0)
	_smear.set_shader_parameter("margin_px", 24.0)
	_smear.set_shader_parameter("strength", 0.8)
	_smear.set_shader_parameter("steps", 12)

	_wing_far = _make_wing(Color(1.0, 0.9, 0.7, 0.55), true)     # uzaktaki: soluk, parıltılı
	_wing_near = _make_wing(Color(1.0, 1.0, 1.0, 0.95), false)   # yakındaki: düz piksel, okunaklı

	_aura = ColorRect.new()
	_aura.size = AURA_SIZE
	_aura.position = Vector2(-AURA_SIZE.x / 2.0, FEET.y + 26.0 - AURA_SIZE.y)   # tabanı ayakların biraz altında
	_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aura.z_index = -1
	_aura_mat = ShaderMaterial.new()
	_aura_mat.shader = PILLAR_SHADER
	_aura_mat.set_shader_parameter("color_main", Color(0.62, 0.9, 1.0))
	_aura_mat.set_shader_parameter("color_core", Color(0.95, 1.0, 1.0))
	_aura_mat.set_shader_parameter("ground_y", 0.9)
	_aura_mat.set_shader_parameter("rect_aspect", AURA_SIZE.y / AURA_SIZE.x)
	_aura_mat.set_shader_parameter("beam_width", 0.2)
	_aura_mat.set_shader_parameter("energy", 0.75)
	_aura_mat.set_shader_parameter("rings", 2)
	_aura_mat.set_shader_parameter("ring_perspective", 0.35)
	_aura_mat.set_shader_parameter("ground_glow", 0.0)
	_aura_mat.set_shader_parameter("progress", 0.5)
	_aura.material = _aura_mat
	_aura.modulate.a = 0.0
	_aura.visible = false
	add_child(_aura)

	# Duvarda kayarken sürtünme tozu (duvar tarafı her karede ayarlanır)
	_wall_dust = _emitter(Fx.puff(), 16, 0.4)
	_wall_dust.initial_velocity_min = 15.0
	_wall_dust.initial_velocity_max = 50.0
	_wall_dust.spread = 35.0
	_wall_dust.gravity = Vector2(0, -20)
	_set_size(_wall_dust, 2.0)
	_style(_wall_dust, Color(DUST, 0.8))
	add_child(_wall_dust)

	# Yerde kayarken arkada toz
	_slide_dust = _emitter(Fx.puff(), 22, 0.45)
	_slide_dust.initial_velocity_min = 25.0
	_slide_dust.initial_velocity_max = 80.0
	_slide_dust.spread = 30.0
	_slide_dust.gravity = Vector2(0, -40)
	_set_size(_slide_dust, 2.6)
	_style(_slide_dust, Color(DUST, 0.85))
	add_child(_slide_dust)

	# Süzülürken kanat uçlarından geçen ince hava çizgileri (oyuncuya göre yukarı akar)
	_glide_streaks = _emitter(Fx.streak(), 14, 0.55)
	_glide_streaks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_glide_streaks.emission_rect_extents = Vector2(26, 14)
	_glide_streaks.position = Vector2(0, -6)
	_glide_streaks.direction = Vector2.UP
	_glide_streaks.spread = 6.0
	_glide_streaks.initial_velocity_min = 120.0
	_glide_streaks.initial_velocity_max = 220.0
	_glide_streaks.particle_flag_align_y = true
	_set_size(_glide_streaks, 2.4)
	_style(_glide_streaks, Color(AIR, 0.7), false)
	add_child(_glide_streaks)

	# Yere çakılırken gövdenin üstünde kalan kor çizgileri
	_pound_trail = _emitter(Fx.streak(), 22, 0.35)
	_pound_trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_pound_trail.emission_rect_extents = Vector2(16, 14)
	_pound_trail.position = Vector2(0, -26)
	_pound_trail.direction = Vector2.UP
	_pound_trail.spread = 4.0
	_pound_trail.initial_velocity_min = 220.0
	_pound_trail.initial_velocity_max = 520.0
	_pound_trail.particle_flag_align_y = true
	_set_size(_pound_trail, 3.0)
	_style(_pound_trail, Color(1.0, 0.7, 0.4, 0.9), false)
	_pound_trail.material = _additive()
	add_child(_pound_trail)

	# Yukarı akımda yükselen kıvılcımlar
	_updraft_sparks = _emitter(Fx.spark(), 16, 0.9)
	_updraft_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_updraft_sparks.emission_rect_extents = Vector2(22, 26)
	_updraft_sparks.position = Vector2(0, 0)
	_updraft_sparks.direction = Vector2.UP
	_updraft_sparks.spread = 12.0
	_updraft_sparks.initial_velocity_min = 90.0
	_updraft_sparks.initial_velocity_max = 220.0
	_set_size(_updraft_sparks, 3.0)
	_style(_updraft_sparks, Color(0.85, 0.97, 1.0, 0.95))
	_updraft_sparks.material = _additive()
	add_child(_updraft_sparks)


func _make_wing(tint: Color, glowing: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Fx.wing()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = -Fx.WING_ROOT
	s.self_modulate = tint
	if glowing:
		s.material = _additive()
	s.visible = false
	# Oyuncunun çocuğu olarak sprite'ın hemen ÖNCESİNE: gövdenin arkasında ama meleğin/çevrenin önünde
	player.add_child(s)
	player.move_child(s, player.sprite().get_index())
	return s


# =====================================================================
# Parçacık / efekt yardımcıları
# =====================================================================

func _additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _emitter(tex: Texture2D, amount: int, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = tex
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.gravity = Vector2.ZERO
	p.emitting = false
	return p


func _set_size(p: CPUParticles2D, size: float) -> void:
	p.scale_amount_min = size * 0.8
	p.scale_amount_max = size * 1.25


## Renk (alfa dahil) -> sona doğru saydamlaşır; shrink: yaşam boyunca küçülür
func _style(p: CPUParticles2D, col: Color, shrink := true) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	g.colors = PackedColorArray([col, col, Color(col, 0.0)])
	p.color_ramp = g
	if shrink:
		var c := Curve.new()
		c.add_point(Vector2(0.0, 1.0))
		c.add_point(Vector2(1.0, 0.3))
		p.scale_amount_curve = c


## Dünyaya (oyuncunun arkasına ya da önüne) bir düğüm ekler
func _adopt(n: Node, behind := false) -> void:
	_world.add_child(n)
	if behind and player.get_parent() == _world:
		_world.move_child(n, player.get_index())


## Tek atımlık parçacık patlaması
func _burst(pos: Vector2, tex: Texture2D, amount: int, life: float, dir: Vector2, spread: float,
		vmin: float, vmax: float, col: Color, size := 3.0, grav := Vector2.ZERO, behind := false,
		additive := false, spin := 0.0, align := false, damp := 0.0) -> CPUParticles2D:
	var p := _emitter(tex, amount, life)
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = true   # patlama düğümü yerinde durur: dünya koordinatı gerekmez (dünyaya eklenen world-space parçacıklar çizilmiyordu)
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = grav
	p.damping_min = damp
	p.damping_max = damp
	p.particle_flag_align_y = align
	if spin > 0.0:
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -spin
		p.angular_velocity_max = spin
	_set_size(p, size)
	_style(p, col)
	if additive:
		p.material = _additive()
	_adopt(p, behind)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.35).timeout.connect(p.queue_free)
	return p


## Yerde iki yana saçılan toz kümeleri
func _dust_sides(pos: Vector2, count: int, speed: float, size := 2.8, col := DUST) -> void:
	for s: float in [-1.0, 1.0]:
		_burst(pos + Vector2(s * 6.0, 0), Fx.puff(), count, 0.5, Vector2(s, -0.25), 22.0,
				speed * 0.4, speed, Color(col, 0.9), size, Vector2(0, -25), true)


func _feet() -> Vector2:
	return player.global_position + FEET


func _center() -> Vector2:
	return player.global_position + Vector2(0, -4)


## Sıkışma / uzama: oyuncunun sprite ölçeği kısa sürede 1'e döner
func _stretch(v: Vector2, dur: float) -> void:
	if _squash_tween:
		_squash_tween.kill()
	player.squash = v
	_squash_tween = create_tween()
	_squash_tween.tween_property(player, "squash", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Sprite'ın kopyası: pikseller tek tek sönerek kaybolur (afterimage)
func _ghost(tint: Color, life: float) -> void:
	var src := player.sprite()
	if src == null:
		return
	var g := Sprite2D.new()
	g.texture = src.texture
	g.centered = src.centered
	g.offset = src.offset
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.modulate = tint
	var m := ShaderMaterial.new()
	m.shader = DISSOLVE_SHADER
	m.set_shader_parameter("sensitivity", 0.0)
	g.material = m
	_adopt(g, true)
	g.global_transform = src.global_transform
	g.reset_physics_interpolation()
	var tw := g.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("sensitivity", v), 0.0, 1.0, life)
	tw.tween_callback(g.queue_free)


## Kısa, geniş bir parlama (toplamalı)
func _flash(pos: Vector2, col: Color, scale_: float, dur: float) -> void:
	var s := Sprite2D.new()
	s.texture = Fx.glow()
	s.material = _additive()
	s.modulate = col
	s.scale = Vector2.ONE * scale_
	s.z_index = 2
	_adopt(s)
	s.global_position = pos
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "modulate:a", 0.0, dur)
	tw.tween_property(s, "scale", Vector2.ONE * scale_ * 1.5, dur)
	tw.chain().tween_callback(s.queue_free)


# =====================================================================
# Anlık efektler (action_used / landed)
# =====================================================================

func _on_action(id: String) -> void:
	match id:
		"jump":
			_fx_jump()
		"double_jump":
			_fx_double_jump()
		"wall_jump":
			_fx_wall_jump()
		"dash":
			_fx_dash()
		"slide":
			_fx_slide()
		"pound":
			_fx_pound_start()
		"drop":
			_fx_drop()


func _fx_jump() -> void:
	_stretch(Vector2(0.78, 1.28), 0.24)
	_dust_sides(_feet(), 3, 90.0, 2.4)


func _fx_double_jump() -> void:
	var f := _feet()
	_stretch(Vector2(0.72, 1.32), 0.28)
	_wing_hold = 0.32
	# Altın halka: ayakların altında yassı, bir de içte daha küçük, daha açık
	Fx.ring(_world, f + Vector2(0, -2), GOLD, 200.0, 0.55, 0.3, 0.2, 1)
	Fx.ring(_world, f + Vector2(0, -2), PALE, 120.0, 0.38, 0.3, 0.2, 1, 0.85)
	# Tüy yağmuru: aşağı ve yanlara saçılır, savrularak düşer
	_burst(f, Fx.feather(), 7, 1.0, Vector2.DOWN, 80.0, 90.0, 230.0, Color(1, 1, 1, 1.0), 3.0, Vector2(0, 200), false, false, 220.0, false, 2.5)
	_burst(f, Fx.spark(), 10, 0.6, Vector2.DOWN, 95.0, 60.0, 230.0, PALE, 3.0, Vector2(0, 60), false, true)


func _fx_wall_jump() -> void:
	var f := player.facing()   # duvardan uzağa bakıyoruz
	var wall := player.global_position + Vector2(-f * 17.0, 8.0)
	_stretch(Vector2(0.8, 1.25), 0.22)
	_burst(wall, Fx.puff(), 8, 0.5, Vector2(f, -0.35), 55.0, 60.0, 190.0, Color(DUST, 0.9), 2.8, Vector2(0, -30), true)
	_burst(wall, Fx.spark(), 6, 0.45, Vector2(f, -0.4), 60.0, 80.0, 240.0, PALE, 2.6, Vector2(0, 200), false, true)


func _fx_dash() -> void:
	var d := player.dash_direction()
	var c := _center()
	_ghost_t = 0.0
	_stretch(Vector2(1.4, 0.76), 0.2)
	_flash(c, Color(0.55, 0.9, 1.0, 0.7), 1.1, 0.2)
	# Gövdeden geriye kopan ince hız çizgileri
	_burst(c + Vector2(-d * 6.0, 0), Fx.streak(), 10, 0.3, Vector2(-d, 0), 14.0, 280.0, 640.0,
			Color(AIR, 0.9), 3.0, Vector2.ZERO, true, true, 0.0, true)
	# İnce, dikey halka (yatay atılış için)
	var r := Fx.ring(_world, c + Vector2(-d * 8.0, 0), AIR, 170.0, 0.32, 0.34, 0.18, 1)
	r.rotation = PI / 2.0
	if not player.is_on_floor():
		return
	_burst(_feet() + Vector2(-d * 8.0, 0), Fx.puff(), 4, 0.4, Vector2(-d, -0.2), 25.0, 80.0, 200.0, Color(DUST, 0.85), 2.4, Vector2(0, -30), true)


func _fx_slide() -> void:
	var d := player.slide_direction()
	_stretch(Vector2(1.32, 0.7), 0.2)
	_burst(_feet() + Vector2(-d * 8.0, 0), Fx.puff(), 6, 0.45, Vector2(-d, -0.3), 28.0, 70.0, 190.0, Color(DUST, 0.9), 2.8, Vector2(0, -30), true)


func _fx_pound_start() -> void:
	var c := _center()
	_stretch(Vector2(0.78, 1.3), 0.12)
	_flash(c, Color(1.0, 0.6, 0.4, 0.6), 1.0, 0.18)
	Fx.ring(_world, c, EMBER, 130.0, 0.3, 1.0, 0.18, 1)
	_burst(c, Fx.spark(), 7, 0.4, Vector2.UP, 60.0, 80.0, 220.0, EMBER.lerp(PALE, 0.3), 2.6, Vector2.ZERO, false, true)


func _fx_drop() -> void:
	var f := _feet()
	_burst(f, Fx.spark(), 6, 0.4, Vector2.DOWN, 50.0, 40.0, 130.0, PALE, 2.6, Vector2(0, 150), false, true)
	Fx.ring(_world, f, PALE, 80.0, 0.3, 0.3, 0.22, 1, 0.7)


func _on_landed(speed: float, pounded: bool) -> void:
	var f := _feet()
	if pounded:
		_fx_pound_impact(f)
		return
	var power := clampf((speed - 140.0) / 700.0, 0.0, 1.0)
	_stretch(Vector2(1.08 + 0.32 * power, 0.92 - 0.3 * power), 0.2)
	_dust_sides(f, 2 + int(power * 6.0), 55.0 + 140.0 * power, 2.4 + 1.2 * power)
	if power > 0.5:
		Fx.ring(_world, f, DUST, 90.0 + 120.0 * power, 0.34, 0.28, 0.22, 1, 0.55)


func _fx_pound_impact(f: Vector2) -> void:
	_pound_trail.restart()   # düşüş çizgileri çarpınca kesilsin
	_pound_trail.emitting = false
	_stretch(Vector2(1.55, 0.5), 0.32)
	_flash(f + Vector2(0, -8), Color(1.0, 0.8, 0.55, 0.85), 2.2, 0.25)
	# Şok dalgası: iki yassı halka, biri kor renginde büyük, biri açık ve daha hızlı
	Fx.ring(_world, f, EMBER.lerp(PALE, 0.35), 460.0, 0.6, 0.26, 0.22, 1, 1.3)
	Fx.ring(_world, f, PALE, 280.0, 0.4, 0.26, 0.2, 1, 1.0)
	# Yanlara kaçan büyük toz bulutları, kalkan enkaz ve kıvılcımlar
	_dust_sides(f, 9, 330.0, 4.2)
	_burst(f, Fx.white(), 12, 0.75, Vector2.UP, 58.0, 220.0, 540.0, Color(DEBRIS, 1.0), 3.0, Vector2(0, 1500), false, false, 0.0)
	_burst(f, Fx.spark(), 12, 0.55, Vector2.UP, 80.0, 160.0, 430.0, EMBER.lerp(PALE, 0.4), 3.0, Vector2(0, 900), false, true)
	Fx.shake(self, 5.0)


func _exit_tree() -> void:
	if is_instance_valid(_wing_far):
		_wing_far.queue_free()
	if is_instance_valid(_wing_near):
		_wing_near.queue_free()


func _on_respawned() -> void:
	if _squash_tween:
		_squash_tween.kill()
	player.squash = Vector2.ONE
	_wing_amount = 0.0
	_wing_hold = 0.0
	_set_aura(false, true)
	var spr := player.sprite()
	if spr:
		spr.material = null
	_smear_on = false


# =====================================================================
# Süregelen durumlar
# =====================================================================

func _physics_process(delta: float) -> void:
	if player == null or _world == null:
		return
	var vel := player.velocity
	var on_floor := player.is_on_floor()

	# --- Dash: arkada soluyan görüntüler
	if player.is_dashing():
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.03
			_ghost(Color(0.55, 0.9, 1.0, 0.8), 0.32)

	# --- Yere çakılma: uzamış gövde, arkada kor çizgileri
	# Yere değdiği karede Player hâlâ "pounding" der: o karede şekli geri vermek, çarpma efektinin
	# başlattığı sıkışma tween'ini öldürüp sprite'ı sonsuza dek uzun bırakıyordu.
	var pounding := player.is_pounding() and not on_floor
	if pounding:
		if _squash_tween:
			_squash_tween.kill()
		player.squash = Vector2(0.8, 1.25)
	elif (_squash_tween == null or not _squash_tween.is_running()) and not player.squash.is_equal_approx(Vector2.ONE):
		player.squash = player.squash.lerp(Vector2.ONE, 0.35)   # güvenlik ağı: tween yoksa normale dön
	_pound_trail.emitting = pounding

	# --- Smear (dash / çakılma / hızlı kayma): sprite'ın arkasında iz bırakır
	_update_smear(vel, on_floor)

	# --- Kanatlar: süzülürken (ve çift zıplamada) açılır
	var gliding := player.is_gliding()
	var want := 1.0 if (gliding or _wing_hold > 0.0) else 0.0
	_wing_hold = maxf(0.0, _wing_hold - delta)
	_wing_amount = move_toward(_wing_amount, want, delta * (9.0 if want > _wing_amount else 5.0))
	_wing_t += delta
	_update_wings()
	var riding := player.riding_updraft()
	_glide_streaks.emitting = gliding and not riding and vel.y > 20.0

	# --- Yukarı akım: ışık sütunu ve kıvılcımlar
	_set_aura(riding)
	_updraft_sparks.emitting = riding

	# --- Duvarda kayma
	var side := player.wall_side()
	_wall_dust.emitting = side != 0.0 and vel.y > 30.0
	if side != 0.0:
		_wall_dust.position = Vector2(side * 16.0, 4.0)
		_wall_dust.direction = Vector2(-side * 0.5, -1.0)

	# --- Yerde kayma
	var sliding := player.is_sliding() and on_floor and absf(vel.x) > 90.0
	_slide_dust.emitting = sliding
	if sliding:
		var d := player.slide_direction()
		_slide_dust.position = FEET + Vector2(-d * 12.0, -2.0)
		_slide_dust.direction = Vector2(-d, -0.4)

	# --- Koşarken ayak tozu
	if on_floor and absf(vel.x) > 170.0 and not player.is_sliding() and not player.is_dashing():
		_run_t -= delta
		if _run_t <= 0.0:
			_run_t = 0.17
			var back := -signf(vel.x)
			_burst(_feet() + Vector2(back * 6.0, 0), Fx.puff(), 1, 0.35, Vector2(back, -0.5), 30.0, 15.0, 45.0,
					Color(DUST, 0.65), 2.0, Vector2(0, -20), true)
	else:
		_run_t = 0.0


func _update_smear(vel: Vector2, on_floor: bool) -> void:
	var spr := player.sprite()
	if spr == null:
		return
	var tint := Color.WHITE
	var active := false
	if player.is_dashing():
		active = true
		tint = Color(0.6, 0.95, 1.0)
	elif player.is_pounding():
		active = true
		tint = Color(1.0, 0.7, 0.5)
	elif player.is_sliding() and on_floor and vel.length() > 350.0:
		active = true
		tint = Color(0.88, 0.7, 1.0)
	if not active:
		if _smear_on:
			spr.material = null
			_smear_on = false
		return
	# Hız sprite'ın kendi eksenlerinde, doku pikseli / saniye (sprite ölçeği PIXEL, yatay ayna için x işareti)
	var local := Vector2(vel.x * signf(spr.scale.x), vel.y) / Fx.PIXEL
	_smear.set_shader_parameter("velocity", local)
	_smear.set_shader_parameter("smear_tint", tint)
	if not _smear_on:
		spr.material = _smear
		_smear_on = true


func _update_wings() -> void:
	var show := _wing_amount > 0.01
	_wing_far.visible = show
	_wing_near.visible = show
	if not show:
		return
	var f := player.facing()
	var spread := _wing_amount
	var rate := 24.0 if _wing_hold > 0.0 else 6.5
	var flap := sin(_wing_t * rate)
	var amp := 0.5 if _wing_hold > 0.0 else 0.16
	var s := 2.2 * (0.45 + 0.55 * spread)   # kanat dokusu ~2x: gövdeye göre orantılı
	# Uzaktaki kanat daha yukarıda ve soluk, yakındaki biraz aşağıda ve parlak
	_wing_far.position = SHOULDER + Vector2(-f * 2.0, -4.0)
	_wing_far.scale = Vector2(-f * s * 1.08, s * 1.08)
	_wing_far.rotation = -f * (0.22 + amp * flap)
	_wing_far.modulate.a = spread
	_wing_near.position = SHOULDER + Vector2(-f * 4.0, 1.0)
	_wing_near.scale = Vector2(-f * s, s)
	_wing_near.rotation = -f * (-0.08 + amp * sin(_wing_t * rate + 0.9))
	_wing_near.modulate.a = spread


func _set_aura(on: bool, instant := false) -> void:
	if on == _aura_on and not instant:
		return
	_aura_on = on
	if _aura_tween:
		_aura_tween.kill()
	if instant:
		_aura.visible = on
		_aura.modulate.a = 1.0 if on else 0.0
		return
	if on:
		_aura.visible = true
		_aura_mat.set_shader_parameter("progress", 0.0)   # sütun yerden fırlar
		_aura_tween = create_tween().set_parallel()
		_aura_tween.tween_property(_aura, "modulate:a", 1.0, 0.25)
		_aura_tween.tween_method(func(v: float) -> void: _aura_mat.set_shader_parameter("progress", v), 0.0, 0.5, 0.45)
	else:
		_aura_tween = create_tween()
		_aura_tween.tween_property(_aura, "modulate:a", 0.0, 0.3)
		_aura_tween.tween_callback(func() -> void: _aura.visible = false)
