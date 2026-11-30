class_name Sfx
## Audio autoload'una statik kısayol: Sfx.play("jump"), Sfx.music(Sfx.MUSIC_FOREST).
## Autoload'u çalışma anında bulur; böylece autoload'un olmadığı durumlarda (test betikleri,
## editör) çağrılar sessizce hiçbir şey yapmaz.

## Müzik yerleşimi (lisanslar: assets/audio/music/README.txt)
const MUSIC_MENU := "res://assets/audio/music/field_of_dreams.ogg"        ## ana menü
const MUSIC_FOREST := "res://assets/audio/music/melek_forest.ogg"         ## Bölüm 1 (bizim parça)
const MUSIC_MOUNTAIN := "res://assets/audio/music/snowfall.ogg"           ## Bölüm 2
const MUSIC_CLOUDS := "res://assets/audio/music/happy_lullaby.ogg"        ## Bölüm 3
const MUSIC_CUTSCENE := "res://assets/audio/music/mysterious_ambience.ogg" ## ara sahneler


static func play(id: String, volume_db := 0.0) -> void:
	var a := _audio()
	if a:
		a.sfx(id, volume_db)


static func music(path: String) -> void:
	var a := _audio()
	if a:
		a.play_music(path)


static func stop_music() -> void:
	var a := _audio()
	if a:
		a.stop_music()


static func _audio() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Audio") if tree else null
