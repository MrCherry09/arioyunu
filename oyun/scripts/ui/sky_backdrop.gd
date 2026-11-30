class_name SkyBackdrop
extends Control
## Menülerin arka planı: gece göğü, elle çizilmiş yıldızlar ve parıltılar, ara sıra kayan bir ışık
## (oyunun açılışındaki düşen melek) ve istenirse ufukta karalama dağ / çam silüetleri. Tamamen koddan çizilir.
## (Çizgiler Squiggle ile "kaynar": bu düğüm bir Squiggle.mount() içine konur.)

@export var top := Doodle.NIGHT_TOP
@export var bottom := Doodle.NIGHT_BOTTOM
@export var star_count := 70
@export var horizon := true          ## Altta dağ ve ağaç çizimleri
@export var shooting_stars := true

const STAR_STEP := 1.0 / 20.0       ## Yıldız parıltısı saniyede 20 kez yenilenir (web'de GDScript yavaş)

var _stars: Array = []                ## [pozisyon (0-1), boyut, faz, hız, tür]
var _star_acc := 0.0
var _shooter: Control                 ## Kayan ışık katmanı: sadece ışık görünürken yenilenir
var _shooter_was_on := false
var _shoot_t := 2.0                   ## Bir sonraki kayan ışığa kalan süre
var _shoot := {}                      ## Aktif kayan ışık: {p, v, life}
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.fill(self)
	_rng.seed = 7
	for i in star_count:
		_stars.append([Vector2(_rng.randf(), _rng.randf() * (0.7 if horizon else 1.0)),
				_rng.randf_range(0.6, 1.5), _rng.randf() * TAU, _rng.randf_range(0.8, 2.2), _rng.randi() % 3])
	if shooting_stars:
		_shooter = PaintLayer.new(_draw_shooter)
		add_child(_shooter)
	if horizon:  # dağ ve çamlar hareket etmez: katman sadece boyut değişince yeniden çizilir
		add_child(PaintLayer.new(_draw_horizon))


func _process(delta: float) -> void:
	_t += delta
	if shooting_stars:
		_shoot_t -= delta
		if _shoot_t <= 0.0 and _shoot.is_empty():
			_shoot_t = _rng.randf_range(4.0, 8.0)
			_shoot = {"p": Vector2(_rng.randf_range(0.3, 0.95), _rng.randf_range(0.02, 0.2)) * size,
					"v": Vector2(-1.0, 0.55).normalized() * _rng.randf_range(420.0, 560.0), "life": 1.2}
		if not _shoot.is_empty():
			_shoot["p"] += _shoot["v"] * delta
			_shoot["life"] -= delta
			if _shoot["life"] <= 0.0:
				_shoot = {}
		var on := not _shoot.is_empty()
		if on or _shooter_was_on:
			_shooter.queue_redraw()
		_shooter_was_on = on
	_star_acc += delta
	if _star_acc >= STAR_STEP:
		_star_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var s := size
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
			PackedColorArray([top, top, bottom, bottom]))
	for k in _stars.size():
		var st: Array = _stars[k]
		var tw := 0.5 + 0.5 * sin(_t * st[3] + st[2])
		var p := (st[0] as Vector2) * s
		var r: float = 5.0 * st[1] * (0.75 + 0.25 * tw)
		var col := Color(Doodle.PAPER, 0.55 + 0.45 * tw)
		match int(st[4]):
			0:  # küçük el çizimi daire
				Doodle.stroke(self, Doodle.circle_points(p, Vector2.ONE * r * 0.5, 0.4, k, 8), col, 2.0, false)
			1:  # dört köşeli parıltı
				Doodle.fill(self, Doodle.star_points(p, r * 1.5, r * 0.35, 4, 0.0, 0.3, k), col)
			_:  # artı
				Doodle.stroke(self, PackedVector2Array([p + Vector2(-r, 0), p + Vector2(r, 0)]), col, 2.2)
				Doodle.stroke(self, PackedVector2Array([p + Vector2(0, -r), p + Vector2(0, r)]), col, 2.2)


## Kayan ışık (yıldızların üstünde, tepelerin altında)
func _draw_shooter(ci: CanvasItem, _s: Vector2) -> void:
	if _shoot.is_empty():
		return
	var head: Vector2 = _shoot["p"]
	var back: Vector2 = -(_shoot["v"] as Vector2).normalized()
	var fade := clampf(_shoot["life"] / 1.2, 0.0, 1.0)
	Doodle.stroke(ci, Doodle.squiggle(head, head + back * 150.0, 5.0, 26.0), Color(Doodle.SUN_LIGHT, fade * 0.8), 3.0)
	Doodle.fill(ci, Doodle.star_points(head, 17.0, 5.0, 4, _t * 2.0), Color(Doodle.SUN_LIGHT, fade))


## Ufuk: karalama tepeler ve çamlar (sabit; bir kez çizilir)
func _draw_horizon(ci: CanvasItem, s: Vector2) -> void:
	_hills(ci, s, 0.80, 0.07, 5.0, Color("2b2358"), Color("6a5fb0"))
	_hills(ci, s, 0.88, 0.05, 9.0, Color("211a47"), Color("5a4f9c"))
	_trees(ci, s, Color("181336"), Color("5a4f9c"))


## Yumuşak tepeler: dolgu + üstünde karalama çizgi
func _hills(ci: CanvasItem, s: Vector2, base: float, amp: float, freq: float, c: Color, line: Color) -> void:
	var top_pts := PackedVector2Array()
	var step := 16.0
	var x := -step
	while x <= s.x + step:
		var y := s.y * (base - amp * (0.6 * sin(x / s.x * freq) + 0.4 * sin(x / s.x * freq * 2.3 + 1.0)))
		top_pts.append(Vector2(x, y))
		x += step
	var poly := top_pts.duplicate()
	poly.append(Vector2(s.x + step, s.y))
	poly.append(Vector2(-step, s.y))
	Doodle.fill(ci, poly, c)
	Doodle.stroke(ci, top_pts, line, 2.6, false)


## Çam çizimleri: iç içe üçgenler, açık renk kenarlı
func _trees(ci: CanvasItem, s: Vector2, c: Color, line: Color) -> void:
	Doodle.fill(ci, PackedVector2Array([Vector2(0, s.y * 0.93), Vector2(s.x, s.y * 0.93), Vector2(s.x, s.y), Vector2(0, s.y)]), c)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var x := -10.0
	while x < s.x + 40.0:
		var h := r.randf_range(46.0, 100.0)
		var w := h * 0.38
		var base_y := s.y * 0.94
		var tiers := 3
		for i in tiers:
			var ty := base_y - h * (i / float(tiers)) * 0.8
			var tw := w * (1.0 - i / float(tiers + 1))
			var tri := PackedVector2Array([Vector2(x - tw, ty), Vector2(x + tw, ty), Vector2(x, ty - h * 0.5)])
			Doodle.fill(ci, tri, c)
			tri.append(tri[0])
			Doodle.stroke(ci, tri, line, 2.2, false)
		x += r.randf_range(30.0, 80.0)
