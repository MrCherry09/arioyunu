extends Node
## GameFlow (autoload): oyunun genel akışı.
##   Yeni oyun  -> yükleme ekranı -> Level 1 (Orman)
##   Level biter -> geçiş cutscene'i -> yükleme ekranı -> sonraki level
## Hikâye seçimleri (kime yardım edildi) leveller arasında burada taşınır. Kayıt sistemi henüz yok:
## bu bilgiler sadece oyun açıkken tutulur.
##
## Gizli debug tuşları (normal oyuncu akışında görünmez, her yerde çalışır):
##   Ctrl + Shift + T       test odaları
##   Ctrl + Shift + 1/2/3   doğrudan o level
##   Ctrl + Shift + N       bulunduğun level'ı bitir (geçişi dene)

const LEVELS := [
	"res://scenes/levels/level_1_forest.tscn",
	"res://scenes/levels/level_2_mountain.tscn",
	"res://scenes/levels/level_3_clouds.tscn",
]
const LEVEL_NAMES := ["Part 1 - The Forest", "Part 2 - The Mountain", "Part 3 - Above the Clouds"]
## Level n bitince oynayacak cutscene
const TRANSITIONS := {1: "forest_to_mountain", 2: "mountain_to_clouds"}

const LOADING_SCENE := "res://scenes/ui/loading_screen.tscn"
const CUTSCENE_SCENE := "res://scenes/cutscenes/cutscene.tscn"
const TEST_ROOMS := "res://scenes/test_rooms.tscn"
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"

## Oturum boyunca hikâye durumu: {"child": "helped"/"skipped"/..., "climber": ..., "spirit": ...}
var story := {}
var current_level := 0
## Tüylerle açılan yetenekler (oturum boyunca): ["double_jump", ...]. Bkz. Abilities
var abilities: Array = []
## Gösterilmiş (yapılmış) eğitim ipuçları: {"jump": true, ...}. Bkz. TutorialHints
var tutorial_done := {}

## Kayıttan devam: level yüklenince Level bunu alıp uygular (bkz. take_resume)
var resume := {}
## false: hata ayıklama atlamasından sonra kayıt yazılmaz (gerçek kayıt bozulmasın)
var saving_enabled := true

## Son kullanılan giriş cihazı: tuş ipuçları (klavye / kol) buna göre çizilir
signal input_device_changed(using_pad: bool)
var using_pad := false

## Yükleme ekranı ve cutscene bu değerleri okur
var pending_scene := ""
var pending_caption := ""
var pending_cutscene := ""
var _after_cutscene_level := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func start_new_game() -> void:
	story = {}
	abilities = []
	tutorial_done = {}
	resume = {}
	saving_enabled = true
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		gm.new_session()
	goto_level(1)


# --- Kaydetme ve devam etme ---

## Kontrol noktasında (ya da level başında: cp_name = "") oyunu kaydet. Başarılıysa true.
func save_checkpoint(level: Node, cp_name: String) -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not saving_enabled or level.get("player") == null:
		return false
	var d: Dictionary = gm.game_data
	d["level"] = level.level_index
	d["checkpoint"] = cp_name
	d["story"] = story.duplicate(true)
	d["abilities"] = abilities.duplicate()
	d["items"] = level.player.items.duplicate(true)
	d["tutorial_done"] = tutorial_done.duplicate(true)
	d["level_state"] = level.get_state()
	return gm.save_game()


## Son kayıttan devam et (ana menü "Continue", duraklatma menüsü "Load Checkpoint")
func continue_game() -> bool:
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not gm.load_game():
		return false
	var d: Dictionary = gm.game_data
	story = (d["story"] as Dictionary).duplicate(true)
	abilities = (d["abilities"] as Array).duplicate()
	tutorial_done = (d["tutorial_done"] as Dictionary).duplicate(true)
	saving_enabled = true
	var lv := int(d["level"])
	resume = {"level": lv, "checkpoint": d["checkpoint"], "items": d["items"], "state": d["level_state"]}
	get_tree().paused = false
	current_level = lv
	load_scene(LEVELS[lv - 1], LEVEL_NAMES[lv - 1])
	return true


## Level açılırken çağırır: bu level için bekleyen devam verisi varsa verir (ve temizler)
func take_resume(level_index: int) -> Dictionary:
	if resume.is_empty() or int(resume.get("level", 0)) != level_index:
		return {}
	var r := resume
	resume = {}
	return r


## Tüy alındı (level çağırır)
func unlock_ability(id: String) -> void:
	if id not in abilities:
		abilities.append(id)


## Level n başlarken en az bu yetenekler açık olsun (doğrudan açılan level / debug için)
func ensure_level_abilities(n: int) -> Array:
	for id: String in Abilities.at_level_start(n):
		unlock_ability(id)
	return abilities


func goto_level(n: int, debug := false) -> void:
	resume = {}
	if debug:
		saving_enabled = false  # hata ayıklama atlaması: gerçek kayıt yazılmasın
	current_level = clampi(n, 1, LEVELS.size())
	load_scene(LEVELS[current_level - 1], LEVEL_NAMES[current_level - 1])


## Level n tamamlandı: varsa geçiş cutscene'i, sonra sonraki level
func complete_level(n: int) -> void:
	if not TRANSITIONS.has(n):
		return  # son level: Gate'ten sonrası henüz yok (level kendisi gösterir)
	play_cutscene(TRANSITIONS[n], n + 1)


func play_cutscene(id: String, then_level: int) -> void:
	pending_cutscene = id
	_after_cutscene_level = then_level
	get_tree().paused = false
	get_tree().change_scene_to_file(CUTSCENE_SCENE)


## Cutscene bitince (ya da atlanınca) çağrılır
func cutscene_finished() -> void:
	pending_cutscene = ""
	if _after_cutscene_level > 0:
		goto_level(_after_cutscene_level)
	else:
		load_scene(MAIN_MENU)


## Sahneyi yükleme ekranı üzerinden aç (arka planda yüklenir)
func load_scene(path: String, caption := "") -> void:
	pending_scene = path
	pending_caption = caption
	get_tree().paused = false
	get_tree().change_scene_to_file(LOADING_SCENE)


func go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU)


func _track_device(event: InputEvent) -> void:
	var pad := using_pad
	if event is InputEventKey or event is InputEventMouseButton:
		pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
	if pad != using_pad:
		using_pad = pad
		input_device_changed.emit(pad)


# --- Gizli debug erişimi ---

func _input(event: InputEvent) -> void:
	_track_device(event)
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not (k.ctrl_pressed and k.shift_pressed):
		return
	match k.physical_keycode:
		KEY_T:
			load_scene(TEST_ROOMS, "Test rooms")
		KEY_1:
			goto_level(1, true)
		KEY_2:
			goto_level(2, true)
		KEY_3:
			goto_level(3, true)
		KEY_N:
			var lv := get_tree().get_first_node_in_group("level")
			if lv:
				lv.complete()
		_:
			return
	get_viewport().set_input_as_handled()
