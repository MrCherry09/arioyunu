class_name UiKit
## Arayüzlerin ortak renkleri ve yapı taşları (kâğıt + mürekkep + boya kalemi).
## Düğme, panel, kaydırıcı gibi standart kontrollerin görünümü proje temasındadır (assets/ui/theme.tres,
## stiller DoodleBox); buradakiler temanın kapsamadığı parçalar: etiketler, tuş ipuçları, ikonlar.
## Hareketli "kaynayan çizgi" efekti için bkz. Squiggle.

const INK := Doodle.INK
const PAPER := Doodle.PAPER
const PAPER_DARK := Doodle.PAPER_DARK
const SUN := Doodle.SUN
const SUN_LIGHT := Doodle.SUN_LIGHT
const CORAL := Doodle.CORAL
const MINT := Doodle.MINT
const SKY := Doodle.SKY
const LILAC := Doodle.LILAC
const MUTED := Doodle.MUTED          ## Kâğıt üstünde soluk yazı
const GOOD := Color("3f9a73")        ## Kâğıt üstünde okunur yeşil (tik, başarı)

## Koyu zemin (gece göğü, oyun dünyası) üstündeki yazı: kâğıt rengi, mürekkep dış çizgili
const CHALK := Doodle.PAPER
const CHALK_DIM := Color("b9b2d4")


## Kâğıt üstü yazı. outline > 0 ise açık renk kenarlık (zeminden bağımsız okunsun diye)
static func label(text: String, size := 22, color := INK, outline := 0, outline_color := PAPER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Koyu zemin / oyun dünyası üstündeki yazı: kâğıt rengi harf, mürekkep kenarlı ("etiket" yazısı)
static func chalk(text: String, size := 24, color := CHALK, outline := 7) -> Label:
	return label(text, size, color, outline, INK)


static func box(fill := PAPER, margin := 22.0, shadow := Vector2(5, 6), corner := 14.0, line_width := 3.2,
		ink := INK, wobble := 1.9) -> DoodleBox:
	var b := DoodleBox.new()
	b.fill = fill
	b.ink = ink
	b.corner = corner
	b.line_width = line_width
	b.wobble = wobble
	b.shadow = shadow
	b.set_content_margin_all(margin)
	return b


## Hazır panel: kâğıt dolgulu kutu
static func panel(fill := PAPER, margin := 22.0, shadow := Vector2(5, 6)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(fill, margin, shadow))
	return p


## Kontrolü ebeveyninin tamamına yay
static func fill(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func spacer(h: float, w := 0.0) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(w, h)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


## El çizimi ikon (tüy, kilit, ışık topu, tik...). Bkz. DoodleIcon
static func icon(kind: String, size := 32.0, color := Doodle.SUN_LIGHT) -> DoodleIcon:
	var i := DoodleIcon.new()
	i.kind = kind
	i.color = color
	i.custom_minimum_size = Vector2(size, size)
	return i


## Tuş ipucu satırı. keys: [[eylem, eylem], [eylem]] — içtekiler birlikte (+), dıştakiler alternatif (/).
## pad: kol glifleri mi, klavye mi? Sağ-sol yürüme kolda tek bir çubuk glifi olarak çizilir.
static func controls(keys: Array, pad: bool, height := 30.0, sep_color := MUTED) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pad and keys.size() == 2 and keys[0] == ["move_left"] and keys[1] == ["move_right"]:
		row.add_child(InputGlyph.stick_both(height))
		return row
	for i in keys.size():
		if i > 0:
			row.add_child(_sep("/", height, sep_color))
		var chord: Array = keys[i]
		for j in chord.size():
			if j > 0:
				row.add_child(_sep("+", height, sep_color))
			row.add_child(InputGlyph.for_action(chord[j], pad, height))
	return row


static func _sep(s: String, height: float, color: Color) -> Label:
	var l := label(s, int(height * 0.75), color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = height
	return l


## Piksel art şablondan büyütülmüş ikon (oyun içi nesneleri göstermek için; arayüz çizimleri için icon() kullan)
static func pixel_icon(rows: Array, palette: Dictionary, scale := 3) -> TextureRect:
	var t := TextureRect.new()
	t.texture = PixelArt.texture(rows, palette)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = t.texture.get_size() * scale
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Son kullanılan cihaz kol mu? (GameFlow izler)
static func using_pad(from: Node) -> bool:
	var flow := from.get_node_or_null("/root/GameFlow")
	return flow != null and flow.using_pad


## Cihaz değişince çağrılacak fonksiyonu bağla (GameFlow yoksa hiçbir şey yapmaz)
static func on_device_changed(from: Node, callback: Callable) -> void:
	var flow := from.get_node_or_null("/root/GameFlow")
	if flow:
		flow.input_device_changed.connect(callback)
