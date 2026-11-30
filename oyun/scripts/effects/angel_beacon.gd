class_name AngelBeacon
extends Node2D
## Düşen meleğin yerini gösteren ışık sütunu: gökten inen piksel ışınlar (assets/shaders/pixelated_god_rays.gdshader, CC0).
## Melek ekran dışındayken ekranın kenarında ona bakan küçük bir ok da çıkar.
## Orijin meleğin ayak hizasında. Melek yanımıza gelince fade_out() çağrılır.

const SHADER := preload("res://assets/shaders/pixelated_god_rays.gdshader")
const PIXEL := 3.0                          ## 1 ışın pikseli = 3 ekran pikseli (karakterlerle aynı)

@export var beam_texels := Vector2i(150, 330)   ## Işın dokusunun boyutu (piksel); ekranda x3
@export var spread := 0.5                       ## Üstte ne kadar dar (0 = çok dar sivri, 1 = dikdörtgen)
@export var ray_color := Color(1.0, 0.86, 0.5, 1.0)

static var _noise: ImageTexture

var _sprite: Sprite2D
var _glow: Sprite2D
var _mat: ShaderMaterial
var _layer: CanvasLayer
var _pointer: Control
var _t := 0.0
var _opacity := 1.0
var _fading := false


func _ready() -> void:
	z_index = 6   # dünyanın üstünde, karakterlerin (9-10) altında
	var img := Image.create(beam_texels.x, beam_texels.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.scale = Vector2.ONE * PIXEL
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Alt kenarı ayakların biraz altında; ışın yukarıdan (gökyüzünden) iner, altta söner
	_sprite.position = Vector2(0, 8.0 - beam_texels.y * PIXEL / 2.0)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("noiseTex", _noise_texture())
	# Üstte dar, altta geniş ve yatayda ortalı bir koni (bkz. gölgelendirici: dönüş + konum bu orana bağlı)
	var a := asin(0.5 * (1.0 - spread))
	_mat.set_shader_parameter("angle", a)
	_mat.set_shader_parameter("position", 0.5 * (cos(a) - spread) / (cos(a) + sin(a)))
	_mat.set_shader_parameter("spread", spread)
	_mat.set_shader_parameter("cutoff", 0.0)
	_mat.set_shader_parameter("falloff", 0.09)
	_mat.set_shader_parameter("edge_fade", 0.28)
	_mat.set_shader_parameter("speed", 0.8)
	_mat.set_shader_parameter("ray_color", ray_color)
	_mat.set_shader_parameter("ray1_density", 7.0)
	_mat.set_shader_parameter("ray2_density", 26.0)
	_mat.set_shader_parameter("ray2_intensity", 0.5)
	_mat.set_shader_parameter("pixelSizeScale", 1.0)
	_mat.set_shader_parameter("quantize_colors", true)
	_mat.set_shader_parameter("color_levels", 6)
	_mat.set_shader_parameter("blend_mode", 0)
	_sprite.material = _mat
	add_child(_sprite)

	# Işığın indiği yerde yumuşak bir parıltı
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.9, 0.55, 0.75), Color(1.0, 0.9, 0.55, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_glow = Sprite2D.new()
	_glow.texture = gt
	_glow.position = Vector2(0, -50)
	_glow.scale = Vector2(2.6, 1.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	add_child(_glow)

	# Ekran kenarı oku (melek görüş dışındayken)
	_layer = CanvasLayer.new()
	_layer.layer = 3
	add_child(_layer)
	var host := Squiggle.mount(_layer, 1.4)
	_pointer = Control.new()
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(_pointer)
	var lab := UiKit.chalk("The angel", 28, UiKit.CHALK, 8)
	lab.position = Vector2(-150, -26)
	_pointer.add_child(lab)
	var arrow := UiKit.icon("arrow", 44.0, UiKit.CHALK)
	arrow.ink = UiKit.CHALK
	arrow.position = Vector2(-48, -22)
	_pointer.add_child(arrow)
	_pointer.hide()


static func _noise_texture() -> ImageTexture:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.frequency = 0.5   # yüksek: komşu hücreler birbirinden bağımsız → ayrı ışınlar
		n.seed = 4
		_noise = ImageTexture.create_from_image(n.get_seamless_image(256, 256))
	return _noise


func _process(delta: float) -> void:
	_t += delta
	var pulse := 0.88 + 0.12 * sin(_t * 1.7)
	_mat.set_shader_parameter("opacity", _opacity * pulse)
	_glow.modulate.a = _opacity * (0.7 + 0.3 * sin(_t * 2.3))
	# Melek görüş dışında mı: kenarda ok göster
	var xf := get_viewport().get_canvas_transform()
	var sp := xf * global_position
	var vp := get_viewport_rect().size
	# Melek hep sağda (açılış alanında oyuncunun önünde): sadece sağ kenarda ok
	_pointer.visible = sp.x > vp.x - 60.0 and not _fading
	if _pointer.visible:
		_pointer.position = Vector2(vp.x - 14.0 + sin(_t * 4.0) * 5.0, vp.y * 0.42)


func hide_pointer() -> void:
	_pointer.hide()
	_fading = true


## Işın söner ve düğüm kalkar
func fade_out(duration := 1.6) -> void:
	_fading = true
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _opacity = v, 1.0, 0.0, duration)
	tw.tween_callback(queue_free)
