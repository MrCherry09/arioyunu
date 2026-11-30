extends Node
## GameManager — Oyunun genel durumunu yöneten global tekil (autoload): kayıt dosyası ve sahne geçişleri.
##
## Kayıt: user://savegame.json. Oyun KONTROL NOKTALARINDA kaydedilir (bkz. GameFlow.save_checkpoint,
## elements/checkpoint.gd). Kayıtta: level, kontrol noktası adı, hikâye seçimleri, açık yetenekler, envanter,
## eğitim ipuçları, level'ın kendi durumu (questler, bulunan ışık topları, bulmaca bayrakları) ve oynama süresi.
## Devam etmek için GameFlow.continue_game().
##   • save_game()    → game_data'yı diske yazar (önce geçici dosyaya, sonra yerine: yarım kayıt kalmaz)
##   • load_game()    → diskten okur, doğrular, game_data'yı günceller
##   • has_save(), save_info(), delete_save()
##
## Profil (user://profile.json): kayıttan AYRI, kalıcı bilgiler. Şimdilik bitirilen sonlar (rozetler):
## yeni oyun ya da kaydı silmek rozetleri silmez. unlock_ending(), has_ending(), earned_endings().

# ── Sinyaller ─────────────────────────────────────────────────────────
signal game_loaded(data: Dictionary)
signal game_saved
## Sahne değiştiğinde tetiklenir (geçiş efektleri için kullanılabilir).
signal scene_changing(scene_path: String)

# ── Sabitler ──────────────────────────────────────────────────────────
const DEFAULT_SAVE_PATH := "user://savegame.json"
const VERSION := 2
const DEFAULT_PROFILE_PATH := "user://profile.json"
const PROFILE_VERSION := 1

## Kayıt dosyasının yolu. Testler bunu başka bir dosyaya çevirir: gerçek kayıt bozulmasın.
## (Profil dosyası da buna göre ayrılır: kayıt yolu değişince profil yeniden okunur.)
var save_path := DEFAULT_SAVE_PATH:
	set(v):
		save_path = v
		load_profile()

## Kalıcı profil: {"version": 1, "endings": {"wings": {"count": 2, "first": "..."}}, "again": false}
var profile: Dictionary = {}

# ── Durum ─────────────────────────────────────────────────────────────
var game_data: Dictionary = {}

## Oturum başlangıcından bu yana geçen süre (kaydetme için birikir).
var _session_start := 0.0
var _base_time := 0.0   ## Yüklenen kayıttaki toplam süre


func _ready() -> void:
	# Sahne ağacı her zaman çalışsın (pause menüde bile autoload'lar durmaz)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_session_start = Time.get_ticks_msec() / 1000.0
	game_data = blank_data()
	load_profile()


static func blank_data() -> Dictionary:
	return {
		"version": VERSION,
		"level": 1,
		"checkpoint": "",
		"story": {},
		"abilities": [],
		"items": {},
		"tutorial_done": {},
		"level_state": {},
		"play_time_sec": 0.0,
		"saved_at": "",
	}


# ── Kaydetme / Yükleme ───────────────────────────────────────────────

## Geçerli `game_data`'yı diske yazar. Başarılıysa `true` döner.
func save_game() -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	game_data["version"] = VERSION
	game_data["play_time_sec"] = _base_time + (now - _session_start)
	game_data["saved_at"] = Time.get_datetime_string_from_system(false, true)

	var tmp := save_path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_warning("GameManager: Kayıt dosyası açılamadı – %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(game_data, "\t"))
	file.close()
	var dir := DirAccess.open(save_path.get_base_dir())
	if dir == null or dir.rename(tmp.get_file(), save_path.get_file()) != OK:
		# Üstüne yazılamadıysa (bazı sistemlerde hedef varken rename olmaz) önce eskisini sil
		DirAccess.remove_absolute(save_path)
		if DirAccess.rename_absolute(tmp, save_path) != OK:
			push_warning("GameManager: Kayıt yerine konamadı.")
			return false
	game_saved.emit()
	return true


## Diskten okuyup `game_data`'yı günceller. Dosya yoksa ya da bozuksa `false` döner (oyun etkilenmez).
func load_game() -> bool:
	var data := _read_file()
	if data.is_empty():
		return false
	game_data = data
	_base_time = float(data.get("play_time_sec", 0.0))
	_session_start = Time.get_ticks_msec() / 1000.0
	game_loaded.emit(game_data)
	return true


## Yeni oyun: boş kayıt verisi, süre sıfırdan
func new_session() -> void:
	game_data = blank_data()
	_base_time = 0.0
	_session_start = Time.get_ticks_msec() / 1000.0


## Dosyayı okuyup doğrular; geçersizse boş sözlük döner
func _read_file() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		push_warning("GameManager: Kayıt okunamadı – %s" % error_string(FileAccess.get_open_error()))
		return {}
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	file.close()
	if err != OK or not json.data is Dictionary:
		push_warning("GameManager: Kayıt bozuk (JSON) – yok sayıldı.")
		return {}
	var d: Dictionary = json.data
	var lv := int(d.get("level", 0))
	if int(d.get("version", 0)) < 2 or lv < 1 or lv > 3:
		push_warning("GameManager: Kayıt sürümü/level geçersiz – yok sayıldı.")
		return {}
	var out := blank_data()
	for k: String in out:
		if d.has(k):
			out[k] = d[k]
	out["level"] = lv
	return out


## Kayıt dosyası var ve geçerli mi?
func has_save() -> bool:
	return not _read_file().is_empty()


## Ana menüdeki "Continue" için kısa özet: {"level", "checkpoint", "title", "summary"} (kayıt yoksa boş)
func save_info() -> Dictionary:
	var d := _read_file()
	if d.is_empty():
		return {}
	var flow := get_node_or_null("/root/GameFlow")
	var lv: int = d["level"]
	var title: String = flow.LEVEL_NAMES[lv - 1] if flow else "Part %d" % lv
	var mins := int(float(d.get("play_time_sec", 0.0)) / 60.0)
	var t := "%dh %02dm" % [mins / 60, mins % 60] if mins >= 60 else "%d min" % mins
	return {"level": lv, "checkpoint": d["checkpoint"], "title": title, "summary": "%s, %s" % [title, t]}


## Kayıt dosyasını siler.
func delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)


# ── Profil: bitirilen sonlar (rozetler) ─────────────────────────────

static func blank_profile() -> Dictionary:
	return {"version": PROFILE_VERSION, "endings": {}, "again": false}


## Profil dosyasının yolu: gerçek kayıt yolundaysa user://profile.json, testlerde kayda bitişik ayrı bir dosya
func profile_path() -> String:
	return DEFAULT_PROFILE_PATH if save_path == DEFAULT_SAVE_PATH else save_path + ".profile"


func load_profile() -> void:
	profile = blank_profile()
	var path := profile_path()
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var json := JSON.new()
	var err := json.parse(file.get_as_text())
	file.close()
	if err != OK or not json.data is Dictionary:
		push_warning("GameManager: Profil bozuk – yok sayıldı.")
		return
	var d: Dictionary = json.data
	if d.get("endings") is Dictionary:
		for id: String in StoryData.ENDING_ORDER:   # bilinmeyen kimlikler yok sayılır
			var e = (d["endings"] as Dictionary).get(id)
			if e is Dictionary:
				profile["endings"][id] = {"count": maxi(int((e as Dictionary).get("count", 1)), 1),
						"first": str((e as Dictionary).get("first", ""))}
	profile["again"] = bool(d.get("again", false))


func save_profile() -> bool:
	var path := profile_path()
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_warning("GameManager: Profil yazılamadı – %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(profile, "\t"))
	file.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null or dir.rename(tmp.get_file(), path.get_file()) != OK:
		DirAccess.remove_absolute(path)
		if DirAccess.rename_absolute(tmp, path) != OK:
			push_warning("GameManager: Profil yerine konamadı.")
			return false
	return true


## Bir son bitirildi (rozet). İlk kez ise true döner. Kötü sondan sonra bir sonraki oyunda melek "yine mi sen?" der.
func unlock_ending(id: String) -> bool:
	if not StoryData.ENDINGS.has(id):
		return false
	var endings: Dictionary = profile["endings"]
	var is_new := not endings.has(id)
	if is_new:
		endings[id] = {"count": 1, "first": Time.get_datetime_string_from_system(false, true)}
	else:
		endings[id]["count"] = int(endings[id]["count"]) + 1
	if id == "fall":
		profile["again"] = true
	save_profile()
	return is_new


func has_ending(id: String) -> bool:
	return (profile.get("endings", {}) as Dictionary).has(id)


## Bitirilen sonlar, StoryData.ENDING_ORDER sırasıyla
func earned_endings() -> Array:
	var out := []
	for id: String in StoryData.ENDING_ORDER:
		if has_ending(id):
			out.append(id)
	return out


## Meleğin "yine mi sen?" cümlesi bir kez söylenir (kötü sondan sonraki ilk oyun)
func consume_again() -> bool:
	if not bool(profile.get("again", false)):
		return false
	profile["again"] = false
	save_profile()
	return true


## Tüm rozetleri sil (hata ayıklama ve testler)
func reset_profile() -> void:
	profile = blank_profile()
	if FileAccess.file_exists(profile_path()):
		DirAccess.remove_absolute(profile_path())


# ── Sahne Geçişi ─────────────────────────────────────────────────────

## Verilen sahneye geçer. İleride fade-in/out efekti eklenebilir.
func change_scene(scene_path: String) -> void:
	scene_changing.emit(scene_path)
	# Pause kaldır (menüden oyuna geçerken)
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)


## Ana menüye döner.
func go_to_main_menu() -> void:
	change_scene("res://scenes/ui/main_menu.tscn")


## Yeni oyuna başlar: Level 1 (Orman), yükleme ekranı üzerinden (bkz. GameFlow).
## Test odalarına normal akıştan girilmez; gizli debug tuşu: Ctrl+Shift+T.
func start_game() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow:
		get_tree().paused = false
		flow.start_new_game()
	else:
		change_scene("res://scenes/levels/level_1_forest.tscn")
