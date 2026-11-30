@tool
class_name EditorPreview
## Level nesnelerinin editör önizlemesi.
## Nesneler (NPC, eşya, bölge, kapı...) görsellerini oyun başlayınca _ready() içinde koddan kurar.
## Editörde ise oyun mantığı hiç çalışmaz; onun yerine _draw() bu yardımcılarla basit bir önizleme
## çizer. Böylece level sahneleri editörde açılınca her şey görünür, seçilip sürüklenebilir.
## Bu çizimler sadece editörde yapılır: oyunda hiçbir etkisi yoktur.
##
## Bir nesneye önizleme eklemek için:
##   1) betiğin en üstüne @tool
##   2) _ready()'nin İLK satırı:  if EditorPreview.setup(self): return
##      (editörde oyun mantığı çalışıp sahneye kaydedilen özellikleri değiştirmesin)
##   3) func _draw(): if Engine.is_editor_hint(): ...EditorPreview.box(...) / look(...)
##   4) önizlemeyi etkileyen @export'lara setter: set(v): x = v; queue_redraw()

const FONT_SIZE := 14

static var _tex_cache := {}


## Editördeysek oyun mantığını kapatır, önizlemeyi çizdirir ve true döner (çağıran _ready'den çıksın).
static func setup(ci: CanvasItem) -> bool:
	if not Engine.is_editor_hint():
		return false
	# Not: düğümün kaydedilen özelliklerine (texture_filter gibi) dokunma; sahne dosyası değişmesin
	ci.set_process(false)
	ci.set_physics_process(false)
	ci.queue_redraw()
	return true


## Yarı saydam dolgulu, kenarlı dikdörtgen; istenirse sol üstünde etiket
static func box(ci: CanvasItem, r: Rect2, color: Color, label := "", fill_alpha := 0.18) -> void:
	ci.draw_rect(r, Color(color, fill_alpha))
	ci.draw_rect(r, Color(color, 0.9), false, 2.0)
	if label != "":
		text(ci, r.position + Vector2(4, -6), label, color.lightened(0.35))


## Piksel art görünüm (PixelArt.look kimliği), ayakları `feet` noktasında. Çizilen yüksekliği döndürür.
static func look(ci: CanvasItem, id: String, feet := Vector2.ZERO, tint := Color.WHITE) -> float:
	var tex := texture_for(id)
	if tex == null:
		ci.draw_circle(feet + Vector2(0, -16), 14.0, Color(1, 0, 1, 0.6))  # bilinmeyen görünüm
		return 32.0
	var s := tex.get_size() * PixelArt.PIXEL
	# PixelArt.sprite ile aynı yerleşim: 1 piksel kontur payı, ayak hizası orijinde
	ci.draw_texture_rect(tex, Rect2(feet + Vector2(-s.x / 2.0, -s.y + PixelArt.PIXEL), s), false, tint)
	return s.y


## Yakın komşu filtreli doku (CanvasTexture: düğümün texture_filter ayarını değiştirmeden keskin çizer)
static func texture_for(id: String) -> Texture2D:
	if _tex_cache.has(id):
		return _tex_cache[id]
	var lk := [PixelArt.PLAYER_IDLE, PixelArt.PLAYER_PAL] if id == "player" else PixelArt.look(id)
	var tex: CanvasTexture = null
	if not lk.is_empty():
		tex = CanvasTexture.new()
		tex.diffuse_texture = PixelArt.texture(lk[0], lk[1])
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tex_cache[id] = tex
	return tex


## Konturlu yazı
static func text(ci: CanvasItem, pos: Vector2, s: String, color := Color.WHITE, size := FONT_SIZE) -> void:
	var f := ThemeDB.fallback_font
	ci.draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.85))
	ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Ok (rüzgar yönü, hareket yolu gibi)
static func arrow(ci: CanvasItem, from: Vector2, to: Vector2, color: Color, width := 3.0) -> void:
	ci.draw_line(from, to, color, width)
	var d := (to - from)
	if d.length() < 1.0:
		return
	var n := d.normalized() * 12.0
	ci.draw_line(to, to - n.rotated(0.5), color, width)
	ci.draw_line(to, to - n.rotated(-0.5), color, width)
