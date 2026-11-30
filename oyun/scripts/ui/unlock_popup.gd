class_name UnlockPopup
extends CanvasLayer
## Yeni yetenek kartı: tüy alınınca ortada belirir; yeteneğin adı, ne işe yaradığı ve klavye + kol
## tuşları. Etkileşim / zıplama / onay ile kapanır (çok erken basışlar yok sayılır, yanlışlıkla geçilmesin).
## Açıkken diğer arayüzler gibi oyuncuyu kilitler (group "ui_blockers").
##   await popup.show_ability("glide")

signal closed

const MIN_TIME := 0.6   ## Bu kadar süre geçmeden kapanmaz

var active := false
var _root: Control
var _card: PanelContainer
var _footer: VBoxContainer
var _opened := 0.0
var _feather: DoodleIcon
var _t := 0.0


func _ready() -> void:
	layer = 6
	add_to_group("ui_blockers")
	UiKit.on_device_changed(self, _on_device_changed)


func show_ability(id: String) -> void:
	if active:
		close()
	active = true
	_opened = 0.0
	_build(id)
	await closed


func close() -> void:
	if not active:
		return
	active = false
	var r := _root
	_root = null
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 0.0, 0.18)
	tw.tween_callback(r.get_parent().get_parent().queue_free)
	closed.emit()


func _process(delta: float) -> void:
	if not active:
		return
	_opened += delta
	_t += delta
	if _feather:
		_feather.position.y = sin(_t * 2.4) * 4.0
		_feather.rotation = sin(_t * 1.4) * 0.1
	if _opened >= MIN_TIME and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")
			or Input.is_action_just_pressed("ui_accept")):
		close()


func _build(id: String) -> void:
	var a := Abilities.info(id)
	_root = UiKit.fill(Control.new())
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Her kart kendi Squiggle grubunda: kapanırken grup birlikte silinir (close)
	var host := Squiggle.mount(self, 1.5)
	host.add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(Doodle.NIGHT_TOP, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(UiKit.fill(dim))

	# Kartın arkasında yumuşak altın ışık
	var mid := Control.new()
	mid.set_anchors_preset(Control.PRESET_CENTER)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(mid)
	var glow := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.85, 0.5, 0.45), Color(1.0, 0.85, 0.5, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	glow.texture = gt
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.size = Vector2(820, 820)
	glow.position = -glow.size / 2.0
	glow.pivot_offset = glow.size / 2.0
	mid.add_child(glow)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(UiKit.fill(center))
	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(640, 0)
	_card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 28.0, Vector2(8, 9), 18.0, 3.8, UiKit.INK, 2.0))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	_card.add_child(v)
	var kicker := UiKit.label("A feather of light! New ability", 24, UiKit.CORAL)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kicker)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 104)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(holder)
	_feather = UiKit.icon("feather", 96.0, Doodle.SUN_LIGHT)
	_feather.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_feather.offset_left = -48
	_feather.offset_right = 48
	_feather.pivot_offset = Vector2(48, 48)
	holder.add_child(_feather)
	var title := UiKit.label(a.get("name", id), 56, UiKit.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sq := Control.new()
	sq.custom_minimum_size = Vector2(0, 18)
	sq.draw.connect(func() -> void:
		var w := sq.size.x
		Doodle.stroke(sq, Doodle.squiggle(Vector2(w * 0.3, 9), Vector2(w * 0.7, 9), 3.0, 22.0), Doodle.SUN, 4.5))
	v.add_child(sq)
	var desc := UiKit.label(a.get("desc", ""), 26, UiKit.MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 560
	v.add_child(desc)
	v.add_child(UiKit.spacer(8))

	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.add_theme_constant_override("separation", 60)
	v.add_child(keys)
	for pad: bool in [false, true]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		var cap := UiKit.label("Controller" if pad else "Keyboard", 21, UiKit.CORAL)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(cap)
		var row := UiKit.controls(a.get("keys", []), pad, 42.0)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(row)
		keys.add_child(col)
	if a.get("how", "") != "":
		var how := UiKit.label(a["how"], 22, UiKit.MUTED)
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(how)
	v.add_child(UiKit.spacer(8))
	_footer = VBoxContainer.new()
	_footer.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer.add_theme_constant_override("separation", 6)
	v.add_child(_footer)
	_fill_footer()

	# Giriş: hafif büyüyerek belirsin
	_root.modulate.a = 0.0
	_card.pivot_offset = Vector2(320, 240)
	_card.scale = Vector2(0.9, 0.9)
	var tw := _root.create_tween().set_parallel()
	tw.tween_property(_root, "modulate:a", 1.0, 0.2)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var pulse := glow.create_tween().set_loops()
	pulse.tween_property(glow, "scale", Vector2(1.08, 1.08), 1.2).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "scale", Vector2.ONE, 1.2).set_trans(Tween.TRANS_SINE)


func _fill_footer() -> void:
	if _footer == null or not is_instance_valid(_footer):
		return
	for c in _footer.get_children():
		_footer.remove_child(c)
		c.queue_free()
	var pad := UiKit.using_pad(self)
	for item: Array in [[[["interact"]], "Continue", 34.0], [[["abilities"]], "Abilities screen, any time", 28.0]]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.add_child(UiKit.controls(item[0], pad, item[2]))
		var l := UiKit.label(item[1], 24 if item[1] == "Continue" else 21, UiKit.MUTED)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		_footer.add_child(row)


func _on_device_changed(_pad: bool) -> void:
	if active:
		_fill_footer()
