extends Control
## Yükleme ekranı: GameFlow.pending_scene'i arka planda yükler (load_threaded_request), ilerlemeyi
## gösterir ve yükleme bitince sahneye geçer. Çok hızlı yüklemelerde ekran göz kırpar gibi
## görünmesin diye en az MIN_TIME saniye kalır.

const MIN_TIME := 0.8
const BAR_W := 440.0

const TIPS := [
	"Feathers of light give you new abilities. They always lie on the main path.",
	"Helping people never costs you an ability. It changes the story.",
	"Open Abilities & Skills from the pause menu to see every move, on keyboard and controller.",
	"Light orbs heal the angel. Some are tucked away off the main path.",
	"Checkpoints save the game. Load Checkpoint in the pause menu takes you back.",
]

var _path := ""
var _elapsed := 0.0
var _shown := 0.0
var _bar: Control
var _caption: Label
var _dots: Label
var _angel: Sprite2D
var _failed := false


func _ready() -> void:
	UiKit.fill(self)
	var flow := get_node_or_null("/root/GameFlow")
	_path = flow.pending_scene if flow else ""
	var caption: String = flow.pending_caption if flow else ""

	var sky := SkyBackdrop.new()   # arka plan titremez: Squiggle grubunun dışında
	sky.horizon = false
	sky.shooting_stars = false
	sky.star_count = 50
	add_child(sky)
	var host := Squiggle.mount(self, 1.9)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(UiKit.fill(center))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(v)
	_caption = UiKit.chalk(caption, 54, Doodle.PAPER, 11)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_caption)
	v.add_child(UiKit.spacer(12))

	# Elle çizilmiş ilerleme çubuğu: kâğıt şerit, içi boya kalemiyle dolar
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(BAR_W + 12, 40)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.draw.connect(_draw_bar)
	v.add_child(_bar)
	_dots = UiKit.chalk("Loading", 26, UiKit.CHALK, 7)
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_dots)

	var tip := UiKit.chalk("Tip: " + TIPS[randi() % TIPS.size()], 20, UiKit.CHALK_DIM, 6)
	tip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tip.offset_top = -52
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.add_child(tip)

	# Köşede süzülen küçük melek
	var lk := PixelArt.look("angel")
	_angel = PixelArt.sprite(lk[0], lk[1])
	host.add_child(_angel)

	if _path == "" or not ResourceLoader.exists(_path):
		_fail("Scene not found: " + _path)
		return
	ResourceLoader.load_threaded_request(_path)


func _draw_bar() -> void:
	var r := Rect2(6, 8, BAR_W, 24)
	var pts := Doodle.box_points(r, 10.0, 1.4, 5)
	var sh := pts.duplicate()
	for i in sh.size():
		sh[i] += Vector2(3, 4)
	Doodle.fill(_bar, sh, Color(Doodle.INK, 0.4))
	Doodle.fill(_bar, pts, Doodle.PAPER)
	var w := (BAR_W - 10.0) * clampf(_shown, 0.0, 1.0)
	if w > 4.0:
		var inner := Doodle.box_points(Rect2(11, 12, w, 16), 6.0, 0.8, 9, 14.0)
		Doodle.fill(_bar, inner, Doodle.SUN)
	Doodle.stroke(_bar, Doodle.stroke_loop(pts), Doodle.INK, 3.2)


func _process(delta: float) -> void:
	_elapsed += delta
	_dots.text = "Loading" + ".".repeat(int(_elapsed * 3.0) % 4)
	var vp := get_viewport_rect().size
	_angel.position = Vector2(vp.x - 90, vp.y - 110 + sin(_elapsed * 3.0) * 6.0)
	if _failed or _path == "":
		return
	var progress := []
	var status := ResourceLoader.load_threaded_get_status(_path, progress)
	var p: float = progress[0] if not progress.is_empty() else 0.0
	# Çubuk hem yüklemeyi hem en kısa süreyi gösterir (ikisi de bitince dolar)
	_shown = minf(p, _elapsed / MIN_TIME)
	_bar.queue_redraw()
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			if _elapsed >= MIN_TIME:
				var scene: PackedScene = ResourceLoader.load_threaded_get(_path)
				set_process(false)
				get_tree().change_scene_to_packed(scene)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_fail("Could not load: " + _path)


func _fail(msg: String) -> void:
	_failed = true
	push_error(msg)
	_caption.text = msg
	_dots.text = "Returning to the main menu..."
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
