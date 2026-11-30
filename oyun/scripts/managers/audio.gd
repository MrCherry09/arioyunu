extends Node
## Müzik ve ses efektleri (autoload: Audio). Kodun geri kalanı buna Sfx sınıfı üzerinden ulaşır:
##   Sfx.play("jump")            -> assets/audio/sfx/jump.ogg'u SFX bus'ında çalar
##   Sfx.music(Sfx.MUSIC_FOREST) -> müziği değiştirir (aynı parçaysa baştan başlatmaz)
## Ses dosyaları: CC0 (bkz. assets/audio/sfx/LICENSE.txt). Yeni bir ses eklemek için dosyayı
## sfx/ klasörüne <ad>.ogg olarak koyup Sfx.play("<ad>") demen yeterli.
## Arayüz sesleri (odak değişimi, düğmeye basma) tüm düğmelere otomatik bağlanır.

const SFX_DIR := "res://assets/audio/sfx/"

## Bazı sesler kulağı yormasın diye biraz kısık / perdesi rastgele oynatılır
const VOLUME := {"land": -8.0, "ui_move": -6.0, "slide": -6.0, "orb": -3.0, "portal": -4.0}
const PITCH_JITTER := {"jump": 0.06, "land": 0.1, "orb": 0.08, "smash": 0.08, "switch": 0.05}

const VOICES := 8  ## aynı anda çalabilecek efekt sayısı

var _cache := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_b: AudioStreamPlayer  ## çapraz geçiş için ikinci çalar
var _music_path := ""
var _last_play := {}  ## aynı sesin aynı karede üst üste binmesini önler


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # duraklatma menüsünde de çalsın
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music_b = AudioStreamPlayer.new()
	for m in [_music, _music_b]:
		m.bus = &"Music"
		add_child(m)
	get_viewport().gui_focus_changed.connect(func(_c: Control) -> void: sfx("ui_move"))
	get_tree().node_added.connect(_on_node_added)


func sfx(id: String, volume_db := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_play.get(id, -1000)) < 40:
		return
	_last_play[id] = now
	var stream := _stream(id)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db + float(VOLUME.get(id, 0.0))
	var j: float = PITCH_JITTER.get(id, 0.0)
	p.pitch_scale = 1.0 + randf_range(-j, j)
	p.play()


func play_music(path: String, fade := 1.2) -> void:
	if path == _music_path and _music.playing:
		return
	_music_path = path
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	# Eski parça yavaşça kısılıp durur, yenisi ikinci çalarda açılır (çapraz geçiş)
	_fade_out(_music, fade)
	var tmp := _music
	_music = _music_b
	_music_b = tmp
	_music.stream = stream
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", 0.0, fade)


func stop_music(fade := 1.0) -> void:
	_music_path = ""
	_fade_out(_music, fade)


func _fade_out(p: AudioStreamPlayer, fade: float) -> void:
	if not p.playing:
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -40.0, fade)
	tw.tween_callback(p.stop)


func _stream(id: String) -> AudioStream:
	if not _cache.has(id):
		var path := SFX_DIR + id + ".ogg"
		_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return _cache[id]


func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		(n as BaseButton).pressed.connect(sfx.bind("ui_select"))
