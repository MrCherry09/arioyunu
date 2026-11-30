extends Control
## MainMenu — Oyunun açılış ekranı: düşen meleğin resmi, solda başlık ve düğmeler (melek ortada, boş kalır).
##   • Continue   → (kayıt varsa) son kontrol noktasından devam eder
##   • Play       → yeni oyun (kayıt varsa "New Game"; eski kayıt ilk kontrol noktasında üstüne yazılır)
##   • Settings   → OptionsMenu
##   • Quit
## Yetenekler ekranı burada yok: oyun içinden (duraklatma menüsü) açılır.
## Alt ekranlarda B / Esc geri döner.
## Oyun ilk açıldığında sadece resim, üst ortada logo (başlık + tüy) ve altta yanıp sönen "Press any button to
## continue" görünür (giriş ekranı); herhangi bir tuş, tık veya kol düğmesi logoyu sol sütundaki yerine kaydırır ve
## menünün geri kalanını yavaşça açar. Oyundan menüye dönünce giriş ekranı atlanır.

const OptionsMenu := preload("res://scripts/ui/options_menu.gd")

const ART := preload("res://assets/ui/art/menu_fall.jpg")
const MARGIN_LEFT := 56.0        ## Sol sütunun kenar boşluğu (melek resmin ortasında, solda yer var)
const BUTTON_W := 284.0
const ART_SQUIGGLE := 0.6        ## Arka plan resminin kaynama gücü: arayüzün (2.0) üçte biri, resim sakin kalsın, yazı ve düğmeler öne çıksın
const ART_ZOOM := 1.03           ## Resim hafif büyütülü ve sabit: kaynarken kenarlarda boşluk görünmesin
const LOGO_INTRO_SCALE := 1.1    ## Giriş ekranında logo biraz büyük durur
const LOGO_TOP := 8.0            ## Giriş ekranında logonun üst kenar boşluğu

var _host: Control
var _front: Control
var _btn_container: VBoxContainer
var _sub: Control = null
var _sub_button: Button = null
var _feather: DoodleIcon
var _feather_y := 0.0
var _logo: Control                   ## Başlık + dalgalı çizgi + tüy: girişte üst ortada, menüde sol sütunda
var _logo_slot: Control              ## Sol sütunda logonun yerini tutan boş alan (düğmeler kaymasın)
var _logo_size := Vector2.ZERO
var _logo_k := 0.0                   ## 0: giriş ekranındaki yeri (üst orta, büyük), 1: menüdeki yeri (sol sütun)
var _logo_placed := false
var _prompt: Label                   ## "Press any button to continue" (sadece giriş ekranında, yanıp söner)
var _badges_wrap: Control
var _badges: Array[EndingBadge] = []   ## Sağ üstteki son rozetleri (StoryData.ENDING_ORDER sırasıyla)
var _art: TextureRect
var _hint: HBoxContainer
var _settings_btn: Button
var _saved_label: Label
var _t := 0.0
var _intro := false                  ## giriş ekranı açık mı (sadece resim + başlık)
var _intro_nodes: Array[CanvasItem] = []  ## girişte gizlenen her şey
static var _intro_shown := false     ## giriş ekranı uygulama başına bir kez gösterilir


func _ready() -> void:
	get_tree().paused = false
	GameInput.setup()  # menüde de kol tuşları tanımlı olsun (A: onay, B: geri)
	Sfx.music(Sfx.MUSIC_MENU)
	_build_ui()
	UiKit.on_device_changed(self, _on_device_changed)
	if not _intro_shown:
		_intro_shown = true
		_start_intro()
	else:
		_logo_k = 1.0
		_logo.modulate.a = 0.0   # sütundaki yeri yerleşince (ilk düzen geçişi) görünür
		# Kol/klavye ile gezinebilmek için ilk düğme seçili başlasın
		_btn_container.get_child(0).grab_focus.call_deferred()


## Giriş ekranı: başlık dışındaki her şey saydam. Yerleşim değişmesin diye gizlemek yerine
## saydamlaştırılır; girdi _input'ta yutulur, böylece görünmeyen düğmelere basılamaz.
func _start_intro() -> void:
	_intro = true
	_logo_k = 0.0
	_prompt.visible = true
	_prompt.modulate.a = 0.0
	for n in _intro_nodes:
		n.modulate.a = 0.0


func _input(event: InputEvent) -> void:
	if not _intro:
		return
	var pressed := (event is InputEventKey or event is InputEventMouseButton \
			or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo()
	get_viewport().set_input_as_handled()
	if pressed:
		_end_intro()


func _end_intro() -> void:
	_intro = false
	Sfx.play("ui_select")
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "_logo_k", 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_prompt, "modulate:a", 0.0, 0.25)
	for i in _intro_nodes.size():
		tw.tween_property(_intro_nodes[i], "modulate:a", 1.0, 0.45).set_delay(0.4 + i * 0.07)
	tw.chain().tween_callback(_prompt.hide)
	_btn_container.get_child(0).grab_focus.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	if _feather:
		_feather.position.y = _feather_y + sin(_t * 1.8) * 5.0
		_feather.rotation = sin(_t * 1.1) * 0.08
	_place_logo()
	if _intro:   # "Press any button to continue": yavaşça belirir ve söner
		_prompt.modulate.a = 0.1 + 0.9 * (0.5 - 0.5 * cos(_t * 2.6))


## Logoyu iki yer arasında konumlar: giriş ekranında üst ortada (büyük), menüde sol sütundaki boş alanın üstünde.
## _logo_k geçişi sürer (0 -> 1); her karede hesaplanır, böylece pencere boyutu değişse de doğru kalır.
func _place_logo() -> void:
	if not _logo_placed:
		if not (_intro or _logo_slot.size.y > 1.0):   # menü düzeni henüz kurulmadı
			return
		_logo_placed = true
		_logo.modulate.a = 1.0
	var intro_pos := Vector2((get_viewport_rect().size.x - _logo_size.x * LOGO_INTRO_SCALE) / 2.0, LOGO_TOP)
	var menu_pos := _logo_slot.get_global_rect().position - _front.get_global_rect().position
	var k := smoothstep(0.0, 1.0, _logo_k)
	_logo.position = intro_pos.lerp(menu_pos, k)
	_logo.scale = Vector2.ONE * lerpf(LOGO_INTRO_SCALE, 1.0, k)


# ── UI Oluşturucu ────────────────────────────────────────────────────

func _build_ui() -> void:
	# Arka plan: resim (yerinde durur; arayüz gibi "kaynar") + sol kenarda okunurluk için sıcak koyu gölge.
	# Resmin kendi squiggle grubu var: ayarlardaki "UI Wobble" ikisini birden kapatır.
	var art_host := Squiggle.mount(self, ART_SQUIGGLE)
	_art = TextureRect.new()
	_art.texture = ART
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_host.add_child(UiKit.fill(_art))
	_art.resized.connect(_fit_art)
	_fit_art.call_deferred()
	add_child(PaintLayer.new(_draw_shade))
	_host = Squiggle.mount(self, 2.0)

	_front = UiKit.fill(Control.new())
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.add_child(_front)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(MARGIN_LEFT))
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 44)
	_front.add_child(UiKit.fill(margin))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	margin.add_child(vbox)

	# Logo: başlık + dalgalı çizgi + tüy tek blok. Giriş ekranında üst ortada büyük durur, menü açılınca sol sütundaki
	# yerine kayar (_place_logo). Sütunda aynı boyutta boş bir yer (_logo_slot) ayrılır; düğmeler oynamaz.
	_logo = Control.new()
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.add_child(_logo)
	var logo_box := VBoxContainer.new()
	logo_box.add_theme_constant_override("separation", 2)
	_logo.add_child(logo_box)
	var title := UiKit.chalk("Fallen\nLight", 92, Doodle.PAPER, 15)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("line_spacing", -22)
	logo_box.add_child(title)
	var underline := Control.new()
	underline.custom_minimum_size = Vector2(0, 26)
	underline.draw.connect(func() -> void:
		Doodle.stroke(underline, Doodle.squiggle(Vector2(6, 12), Vector2(maxf(underline.size.x - 14.0, 20.0), 12), 4.0, 26.0), Doodle.SUN, 5.0))
	logo_box.add_child(underline)
	_logo_size = logo_box.get_combined_minimum_size()
	logo_box.size = _logo_size
	_logo.size = _logo_size
	_logo_slot = Control.new()
	_logo_slot.custom_minimum_size = _logo_size
	_logo_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_logo_slot)
	vbox.add_child(UiKit.spacer(18))

	_btn_container = VBoxContainer.new()
	_btn_container.add_theme_constant_override("separation", 12)
	_btn_container.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vbox.add_child(_btn_container)

	var info := _save_info()
	if not info.is_empty():
		_add_button("Continue", _on_continue)
	_add_button("New Game" if not info.is_empty() else "Play", _on_play)
	_settings_btn = _add_button("Settings", _on_settings)
	_add_button("Quit", _on_quit)

	if not info.is_empty():
		_saved_label = UiKit.chalk("Saved: %s" % info.get("summary", ""), 19, UiKit.CHALK, 6)
		vbox.add_child(UiKit.spacer(10))
		vbox.add_child(_saved_label)

	# Başlığın yanında süzülen tüy (düşen meleğin tüyü gibi); logoyla birlikte hareket eder
	_feather = UiKit.icon("feather", 78.0, Doodle.SUN_LIGHT)
	_feather_y = -6.0
	_feather.position = Vector2(_logo_size.x - 24.0, _feather_y)
	_feather.size = Vector2(78, 78)
	_feather.pivot_offset = Vector2(39, 39)
	_logo.add_child(_feather)

	# ── Sürüm (sağ üst) ve gezinme ipucu (sağ alt) ──
	var version_label := UiKit.chalk("v0.1  ·  Godot 4.7", 17, UiKit.CHALK, 5)
	version_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	version_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version_label.offset_right = -16
	version_label.offset_top = 10
	_front.add_child(version_label)

	_hint = HBoxContainer.new()
	_hint.add_theme_constant_override("separation", 8)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -18
	_hint.offset_bottom = -14
	_front.add_child(_hint)
	_fill_hint()
	_build_badges()

	_prompt = UiKit.chalk("Press any button to continue", 30, UiKit.CHALK, 9)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt.offset_top = -96.0
	_prompt.offset_bottom = -44.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.visible = false
	_front.add_child(_prompt)

	_intro_nodes.assign([_btn_container, version_label, _hint, _badges_wrap])
	if _saved_label:
		_intro_nodes.append(_saved_label)


## Resmi ortadan hafifçe büyüt (sabit): squiggle kenarlardaki pikselleri oynatsa da boşluk görünmez
func _fit_art() -> void:
	_art.pivot_offset = _art.size / 2.0
	_art.scale = Vector2.ONE * ART_ZOOM


## Sol kenarda koyu kızıl bir gölge (başlık ve düğmeler resmin üstünde okunsun), altta ince bir şerit
func _draw_shade(ci: CanvasItem, s: Vector2) -> void:
	var dark := Color(0.13, 0.03, 0.05, 0.62)
	var clear := Color(dark, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x * 0.5, 0), Vector2(s.x * 0.5, s.y), Vector2(0, s.y)]),
			PackedColorArray([dark, clear, clear, dark]))
	var low := Color(0.13, 0.03, 0.05, 0.5)
	ci.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.9), Vector2(s.x, s.y * 0.9), Vector2(s.x, s.y), Vector2(0, s.y)]),
			PackedColorArray([Color(low, 0.0), Color(low, 0.0), low, low]))


## Sağ üstte, oyunun bitirilen sonları için rozetler: kazanılan renkli ve adlı, diğerleri "?" (gizli son)
func _build_badges() -> void:
	var gm := get_node_or_null("/root/GameManager")
	var wrap := VBoxContainer.new()
	wrap.name = "Badges"
	wrap.add_theme_constant_override("separation", 2)
	wrap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	wrap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	wrap.offset_right = -18
	wrap.offset_top = 36
	_front.add_child(wrap)
	_badges_wrap = wrap

	var count := 0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for id: String in StoryData.ENDING_ORDER:
		var earned: bool = gm != null and gm.has_ending(id)
		count += 1 if earned else 0
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		var b := EndingBadge.new()
		b.ending = id
		b.earned = earned
		b.custom_minimum_size = Vector2(76, 84)
		var info: Dictionary = StoryData.ENDINGS[id]
		if earned:
			var times: int = int(gm.profile["endings"][id]["count"])
			b.tooltip_text = "%s: %s\n\"%s\"\nReached %d time%s" % [info["kind"].capitalize(), info["name"], info["line"], times, "" if times == 1 else "s"]
		else:
			b.tooltip_text = "A hidden ending. Finish the game to find out."
		col.add_child(b)
		var name_l := UiKit.chalk(info["name"] if earned else "???", 15, UiKit.CHALK if earned else UiKit.CHALK_DIM, 5)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(name_l)
		row.add_child(col)
		_badges.append(b)
	var title := UiKit.chalk("Endings  %d / %d" % [count, StoryData.ENDING_ORDER.size()], 19, UiKit.CHALK, 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wrap.add_child(title)
	wrap.add_child(row)


func _save_info() -> Dictionary:
	var gm := get_node_or_null("/root/GameManager")
	return gm.save_info() if gm and gm.has_method("save_info") else {}


func _fill_hint() -> void:
	for c in _hint.get_children():
		_hint.remove_child(c)
		c.queue_free()
	var pad := UiKit.using_pad(self)
	for item: Array in [[[["ui_up"], ["ui_down"]], "Choose"], [[["ui_accept"]], "Select"]]:
		_hint.add_child(UiKit.controls(item[0], pad, 28.0))
		var l := UiKit.chalk(item[1], 20, UiKit.CHALK, 6)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hint.add_child(l)
		_hint.add_child(UiKit.spacer(0, 10))


func _on_device_changed(_pad: bool) -> void:
	_fill_hint()


func _add_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(BUTTON_W, 54)
	btn.add_theme_font_size_override("font_size", 27)
	btn.pressed.connect(callback)
	_btn_container.add_child(btn)
	return btn


# ── Düğme İşleyicileri ───────────────────────────────────────────────

func _on_play() -> void:
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").start_game()
	else:
		get_tree().change_scene_to_file("res://scenes/levels/level_1_forest.tscn")


func _on_continue() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow and flow.has_method("continue_game"):
		flow.continue_game()


func _open_sub(sub: Control, from: Button) -> void:
	if _sub != null:
		return
	_front.hide()
	_sub = sub
	_sub_button = from
	sub.back_pressed.connect(_on_sub_back)
	_host.add_child(sub)


func _on_settings() -> void:
	_open_sub(OptionsMenu.new(), _settings_btn)


func _on_sub_back() -> void:
	if _sub:
		_sub.queue_free()
		_sub = null
	_front.show()
	if _sub_button:
		_sub_button.grab_focus.call_deferred()


func _on_quit() -> void:
	get_tree().quit()
