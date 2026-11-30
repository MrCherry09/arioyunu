class_name TutorialHints
extends CanvasLayer
## Küçük bir eğitim gibi: oyuncunun bir tuşa ilk kez ihtiyaç duyduğu yerde, ekranın alt ortasında o tuş belirir;
## oyuncu o hareketi yapınca bir tik çizilir ve ipucu kaybolur. Bir daha hiç gösterilmez (kayda girer).
##
## İpuçları level sahnesindeki HintZone düğümleriyle (editörde yerleştirilir) ya da yeni açılan tüy yetenekleriyle istenir.
## Kimlikler Abilities.LIST'tekiyle aynı: move, jump, double_jump, glide, dash, updraft, wall_jump, slide, pound, drop, interact.
## Hangi hareketin yapıldığını Player.action_used sinyali bildirir ("move" ve "interact" için burada ayrıca bakılır).

signal hint_done(id: String)

const MOVE_TIME := 0.6          ## "move" ipucu: bu kadar saniye yürüyünce tamam

var player: Player
var current := ""               ## Şu an gösterilen ipucu kimliği ("" = yok)
var finished := false           ## current yapıldı, tik gösteriliyor

var _queue: Array[String] = []
var _host: Control
var _card: PanelContainer
var _glyphs: HBoxContainer
var _name: Label
var _how: Label
var _tick: DoodleIcon
var _move_t := 0.0
var _was_busy := false
var _tween: Tween


func _ready() -> void:
	layer = 4
	_host = Squiggle.mount(self, 1.3)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER, 14.0, Vector2(5, 6), 16.0, 3.4, UiKit.INK, 1.6))
	_card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_bottom = -92
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	_card.hide()
	_host.add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(row)
	_glyphs = HBoxContainer.new()
	_glyphs.alignment = BoxContainer.ALIGNMENT_CENTER
	_glyphs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_glyphs)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_name = UiKit.label("", 30, UiKit.INK)
	col.add_child(_name)
	_how = UiKit.label("", 20, UiKit.MUTED)
	col.add_child(_how)
	_tick = UiKit.icon("tick", 44.0, UiKit.GOOD)
	_tick.progress = 0.0
	_tick.custom_minimum_size = Vector2(44, 44)
	row.add_child(_tick)
	UiKit.on_device_changed(self, _on_device_changed)


func bind(p: Player) -> void:
	player = p
	p.action_used.connect(_on_action_used)


func _done_map() -> Dictionary:
	var flow := get_node_or_null("/root/GameFlow")
	return flow.tutorial_done if flow else {}


func is_done(id: String) -> bool:
	return _done_map().has(id)


## İpucu iste (yapılmışsa ya da zaten sırada/ekrandaysa bir şey olmaz)
func request(id: String) -> void:
	if id == "" or is_done(id) or id == current or id in _queue or Abilities.info(id).is_empty():
		return
	# Yetenek henüz açık değilse ipucu verme (kilitli bir tuşu öğretme)
	if player and Abilities.is_unlockable(id) and not player.can(id):
		return
	_queue.append(id)
	_next()


## Ekrandaki ipucunu (yapılmadıysa) çek; yeniden istenirse tekrar gelir
func dismiss(id: String) -> void:
	_queue.erase(id)
	if id == current and not finished:
		_hide_card(0.3)
		current = ""
		_next.call_deferred()


func _on_action_used(id: String) -> void:
	complete(id)


## id yapıldı: ekrandaysa tik çiz ve kaldır; sıradaysa sessizce kayda geçir
func complete(id: String) -> void:
	if is_done(id):
		return
	if id == current and not finished:
		_mark_done(id)
		finished = true
		_tick.progress = 0.0
		var tw := _new_tween()
		tw.tween_property(_tick, "progress", 1.0, 0.38).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_card, "scale", Vector2(1.06, 1.06), 0.1)
		tw.tween_property(_card, "scale", Vector2.ONE, 0.12)
		tw.tween_interval(0.7)
		tw.tween_property(_card, "modulate:a", 0.0, 0.45)
		tw.tween_callback(_after_done)
	elif id in _queue:
		_queue.erase(id)
		_mark_done(id)


func _mark_done(id: String) -> void:
	_done_map()[id] = true
	hint_done.emit(id)


func _after_done() -> void:
	current = ""
	finished = false
	_card.hide()
	_next()


func _next() -> void:
	if not is_inside_tree() or current != "" or _queue.is_empty():
		return
	current = _queue.pop_front()
	finished = false
	_move_t = 0.0
	var a := Abilities.info(current)
	_name.text = a.get("name", current)
	_how.text = a.get("how", "")
	_how.visible = _how.text != ""
	_tick.progress = 0.0
	_fill_glyphs()
	_card.scale = Vector2.ONE
	_card.pivot_offset = _card.size / 2.0
	_card.show()
	var tw := _new_tween()
	_card.modulate.a = 0.0
	tw.tween_property(_card, "modulate:a", 1.0, 0.5)


func _hide_card(t: float) -> void:
	var tw := _new_tween()
	tw.tween_property(_card, "modulate:a", 0.0, t)
	tw.tween_callback(_card.hide)


func _new_tween() -> Tween:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	return _tween


func _fill_glyphs() -> void:
	for c in _glyphs.get_children():
		_glyphs.remove_child(c)
		c.queue_free()
	if current == "":
		return
	var keys: Array = Abilities.info(current).get("keys", [])
	_glyphs.add_child(UiKit.controls(keys, UiKit.using_pad(self), 40.0))


func _on_device_changed(_pad: bool) -> void:
	_fill_glyphs()


func _process(delta: float) -> void:
	var busy := DialogueBox.ui_busy(get_tree())
	if busy and not _was_busy and current == "interact" and not finished:
		complete("interact")  # konuşma başladı: "talk" ipucu görevini yaptı
	_was_busy = busy
	if current == "":
		return
	# Konuşma / yetenek kartı açıkken gizli kalsın (tik çizilirken hep görünür)
	_card.visible = not busy or finished
	if current == "move" and not finished and player and not player.input_locked \
			and Input.get_axis("move_left", "move_right") != 0.0:
		_move_t += delta
		if _move_t >= MOVE_TIME:
			complete("move")
