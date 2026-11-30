class_name Squiggle
## Çizgileri "kaynayan" (boiling) el çizimi görünüm veren arayüz efekti (assets/shaders/ui_squiggle.gdshader).
## Bir arayüz, bir CanvasGroup'un içine konur; grup ve gölgelendirici onun çizdiğini gürültüyle kıpırdatır.
## Kullanım (bir arayüz düğümünün _ready'sinde):
##   var host := Squiggle.mount(self)     # Control döner: arayüzü ona ekle (self'e değil)
## Ayarlar > "UI Wobble" kapalıysa strength 0 olur (kıpırdama yok).

const SHADER := preload("res://assets/shaders/ui_squiggle.gdshader")

static var _noise: ImageTexture
static var _materials: Array[ShaderMaterial] = []
static var enabled := true

## Genel yumuşatma: her arayüzün istediği güç bununla çarpılır, hız sabit ve düşük. Hepsini birden ayarlamak için buraya bak.
const STRENGTH_SCALE := 0.3
const DEFAULT_FPS := 3.5


## Dikişsiz gürültü dokusu (bir kez üretilir)
static func noise_texture() -> ImageTexture:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE  # ince oktav yok: pürüzsüz dalgalar
		n.frequency = 0.011
		n.seed = 11
		_noise = ImageTexture.create_from_image(n.get_seamless_image(256, 256))
	return _noise


static func make_material(strength := 1.6, fps := DEFAULT_FPS) -> ShaderMaterial:
	strength *= STRENGTH_SCALE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise", noise_texture())
	m.set_shader_parameter("fps", fps)
	m.set_shader_parameter("strength", strength if enabled else 0.0)
	m.set_meta("strength", strength)
	_materials.append(m)
	return m


## Ayarlardan açıp kapat: tüm arayüzler anında güncellenir
static func set_enabled(on: bool) -> void:
	enabled = on
	_materials = _materials.filter(func(m: ShaderMaterial) -> bool: return is_instance_valid(m))
	for m in _materials:
		m.set_shader_parameter("strength", float(m.get_meta("strength", 1.6)) if on else 0.0)


## parent'ın altına bir CanvasGroup + ekranı kaplayan Control kurar ve o Control'ü döndürür.
## (Control'ün boyutu görünür alana eşitlenir ve pencere değişince güncellenir.)
static func mount(parent: Node, strength := 1.6, fps := DEFAULT_FPS) -> Control:
	var group := CanvasGroup.new()
	group.name = "SquiggleGroup"
	group.material = make_material(strength, fps)
	group.fit_margin = 14.0
	group.clear_margin = 14.0
	parent.add_child(group)
	var host := Control.new()
	host.name = "Host"
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(host)
	var fit := func() -> void:
		host.position = Vector2.ZERO
		host.size = host.get_viewport().get_visible_rect().size
	fit.call()
	host.get_viewport().size_changed.connect(fit)
	return host
