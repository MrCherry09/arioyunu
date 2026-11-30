extends SceneTree
## Oyunun logosunu (başlık + dalgalı çizgi + tüy) şeffaf arka planlı PNG olarak üretir.
## Ana menüdeki logoyla aynı çizim kodunu kullanır (scripts/ui/main_menu.gd), sadece büyütülmüş ve arka plansız.
## Çalıştırma (oyun/ klasöründen; pencereli çalışır, başsız modda çizim yapılmaz):
##   godot --path . -s res://tools/make_logo.gd           (3x ölçek)
##   godot --path . -s res://tools/make_logo.gd -- 5      (5x ölçek)
## Çıktı: assets/ui/art/fallen_light_logo.png

const OUT := "res://assets/ui/art/fallen_light_logo.png"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var k: float = float(args[0]) if args.size() > 0 else 3.0
	var pad := 24.0 * k   # kontur ve tüyün taşmaması için kenar boşluğu

	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.size = Vector2i(64, 64)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var holder := Control.new()
	vp.add_child(holder)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(2.0 * k))
	holder.add_child(box)
	var title := UiKit.chalk("Fallen\nLight", int(92.0 * k), Doodle.PAPER, int(15.0 * k))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("line_spacing", int(-22.0 * k))
	box.add_child(title)
	var underline := Control.new()
	underline.custom_minimum_size = Vector2(0.0, 26.0 * k)
	underline.draw.connect(func() -> void:
		var a := Vector2(6.0 * k, 12.0 * k)
		var b := Vector2(maxf(underline.size.x - 14.0 * k, 20.0 * k), 12.0 * k)
		Doodle.stroke(underline, Doodle.squiggle(a, b, 4.0 * k, 26.0 * k), Doodle.SUN, 5.0 * k))
	box.add_child(underline)
	await process_frame
	var bs := box.get_combined_minimum_size()
	box.size = bs

	var feather := UiKit.icon("feather", 78.0 * k, Doodle.SUN_LIGHT)
	feather.size = Vector2.ONE * 78.0 * k
	feather.position = Vector2(bs.x - 24.0 * k, -6.0 * k)
	holder.add_child(feather)

	# Tüm içeriği (tüy sağ üste taşar) kapsayan tuval
	var top := 6.0 * k
	var right := maxf(bs.x, feather.position.x + feather.size.x)
	holder.position = Vector2(pad, pad + top)
	vp.size = Vector2i(ceili(right + pad * 2.0), ceili(bs.y + top + pad * 2.0))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw

	var img := vp.get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	img = _crop_to_content(_unpremultiply(img), int(8.0 * k))
	var err := img.save_png(OUT)
	print("logo: ", ProjectSettings.globalize_path(OUT), " ", img.get_size(), " ", "ok" if err == OK else "HATA %d" % err)
	quit(0 if err == OK else 1)


## Şeffaf SubViewport çıktısı "premultiplied" gelir (renk x alfa); düz (straight) alfaya çevir, yoksa kenarlar koyu halka olur
func _unpremultiply(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.a < 0.999:
				img.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
	return img


## Boş kenarları kırp: görünen içeriğin etrafında "margin" piksel boşluk bırakır
func _crop_to_content(img: Image, margin: int) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var minx := w
	var maxx := 0
	var miny := h
	var maxy := 0
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.01:
				minx = mini(minx, x)
				maxx = maxi(maxx, x)
				miny = mini(miny, y)
				maxy = maxi(maxy, y)
	var r := Rect2i(minx - margin, miny - margin, maxx - minx + 1 + margin * 2, maxy - miny + 1 + margin * 2)
	return img.get_region(r.intersection(Rect2i(0, 0, w, h)))
