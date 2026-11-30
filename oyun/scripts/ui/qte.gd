class_name QTE
extends CanvasLayer
## Zamanlama mini oyunu: gidip gelen işaret yeşil bölgedeyken etkileşim/zıplama tuşuna bas.
## hits_needed kadar isabet gerekir. Iskalamak sadece bir isabeti geri alır; başarısız olunmaz.
## Bitince on_success çağrılır. Bu sırada oyuncu kilitlidir.

const BAR_W := 360.0
const ZONE_W := 64.0
const SPEED := 1.3   ## saniyede tur

var player: Player
var active := false

var _hits := 0
var _need := 3
var _t := 0.0
var _zone_x := 0.0
var _on_success: Callable
var _root: Control
var _title: Label
var _zone: ColorRect
var _marker: ColorRect
var _pips: Array[ColorRect] = []
var _bar: ColorRect


func _ready() -> void:
	layer = 6
	GameInput.setup()
	add_to_group("ui_blockers")
	var host := Squiggle.mount(self, 1.3)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_root)

	# Kâğıt şerit: üstünde yeşil bölge ve mürekkep işaretçi
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 0.0, Vector2(5, 6), 16.0, 3.4, UiKit.INK, 1.6))
	card.position = Vector2(-BAR_W / 2.0 - 40, -78)
	card.size = Vector2(BAR_W + 80, 196)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(card)
	_bar = ColorRect.new()
	_bar.color = UiKit.PAPER_DARK
	_bar.position = Vector2(-BAR_W / 2.0, 0)
	_bar.size = Vector2(BAR_W, 24)
	_root.add_child(_bar)
	_zone = ColorRect.new()
	_zone.color = UiKit.MINT
	_zone.size = Vector2(ZONE_W, 24)
	_root.add_child(_zone)
	_marker = ColorRect.new()
	_marker.color = UiKit.INK
	_marker.size = Vector2(7, 38)
	_root.add_child(_marker)

	_title = Label.new()
	_title.position = Vector2(-BAR_W / 2.0, -58)
	_title.size = Vector2(BAR_W, 30)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 32)
	_title.add_theme_color_override("font_color", UiKit.INK)
	_root.add_child(_title)
	var hint := Label.new()
	hint.text = "Press F / Space (pad: Y / A) in the green zone"
	hint.position = Vector2(-BAR_W / 2.0 - 60, 38)
	hint.size = Vector2(BAR_W + 120, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 21)
	hint.add_theme_color_override("font_color", UiKit.MUTED)
	_root.add_child(hint)
	_root.hide()


func start(title: String, hits_needed: int, on_success: Callable) -> void:
	_title.text = title
	_need = hits_needed
	_hits = 0
	_t = 0.0
	_on_success = on_success
	for p in _pips:
		p.queue_free()
	_pips.clear()
	for i in _need:
		var p := ColorRect.new()
		p.size = Vector2(16, 16)
		p.position = Vector2(-(_need * 26) / 2.0 + i * 26, 76)
		_root.add_child(p)
		_pips.append(p)
	_new_zone()
	_update_pips()
	active = true
	if player:
		player.input_locked = true
	_root.show()


func _new_zone() -> void:
	_zone_x = randf_range(0.1, 0.9) * (BAR_W - ZONE_W)
	_zone.position = Vector2(-BAR_W / 2.0 + _zone_x, 0)


func _update_pips() -> void:
	for i in _pips.size():
		_pips[i].color = UiKit.MINT if i < _hits else UiKit.PAPER_DARK


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	# Ping-pong: 0 → 1 → 0
	var k := absf(fmod(_t * SPEED * 2.0, 2.0) - 1.0)
	var mx := k * (BAR_W - _marker.size.x)
	_marker.position = Vector2(-BAR_W / 2.0 + mx, -6)

	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"):
		var center := mx + _marker.size.x / 2.0
		if center >= _zone_x and center <= _zone_x + ZONE_W:
			_hits += 1
			_flash(UiKit.MINT)
			if _hits >= _need:
				_finish()
				return
			_new_zone()
		else:
			_hits = maxi(_hits - 1, 0)
			_flash(UiKit.CORAL)
		_update_pips()


func _flash(c: Color) -> void:
	_bar.color = c
	var tw := create_tween()
	tw.tween_property(_bar, "color", UiKit.PAPER_DARK, 0.25)


func _finish() -> void:
	active = false
	_update_pips()
	await get_tree().create_timer(0.3).timeout
	_root.hide()
	if _on_success.is_valid():
		_on_success.call()
	await get_tree().create_timer(0.15).timeout
	if player and not DialogueBox.ui_busy(get_tree()):
		player.input_locked = false
