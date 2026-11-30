@tool
extends Area2D
## Eğitim ipucu bölgesi: oyuncu girince o tuş ekranın alt ortasında belirir, oyuncu o hareketi yapınca tik çizilip kaybolur
## (bkz. TutorialHints). Her ipucu oyunda bir kez gösterilir. Editörde sürüklenip boyutlandırılabilir.
## "Zıplama ilk kez gerektiğinde": zıplama ipucunu ilk boşluğun/engelin hemen öncesine koy.
## Kimlikler: move, jump, double_jump, glide, dash, updraft, wall_jump, slide, pound, drop, interact.
## (double_jump / glide / dash / updraft tüyleri alınınca ipucu zaten kendiliğinden gelir; bölge gerekmez.)

@export_enum("move", "jump", "double_jump", "glide", "dash", "updraft", "wall_jump", "slide", "pound", "drop", "interact") var hint := "jump":
	set(v):
		hint = v
		queue_redraw()
@export var size := Vector2(240, 240):
	set(v):
		size = v
		queue_redraw()
## Bölgeden çıkınca (yapılmadıysa) ipucu çekilsin mi?
@export var dismiss_on_exit := true


func _ready() -> void:
	if EditorPreview.setup(self):
		return
	collision_layer = 0
	collision_mask = 1
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = size / 2.0
	add_child(col)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _hints() -> TutorialHints:
	var lv := get_tree().get_first_node_in_group("level")
	return lv.hints if lv and lv.get("hints") != null else null


func _on_enter(body: Node2D) -> void:
	var h := _hints()
	if body is Player and h:
		h.request(hint)


func _on_exit(body: Node2D) -> void:
	var h := _hints()
	if body is Player and h and dismiss_on_exit:
		h.dismiss(hint)


func _draw() -> void:
	if Engine.is_editor_hint():
		EditorPreview.box(self, Rect2(Vector2.ZERO, size), Color(0.5, 0.9, 0.7), "%s  hint: %s" % [name, hint], 0.07)
