class_name PaintLayer
extends Control
## Şeffaf, tam boy katman: çizimini bir Callable'a bırakır -> painter.call(self, size).
## Ebeveynin her karede yenilenen kısmından ayrı tutulan sabit çizimler için: Godot çizim komutlarını
## önbellekte tutar, katman sadece queue_redraw() ya da boyut değişince yeniden çizilir.
## (Web'de GDScript yavaş: elle çizilmiş şekilleri her karede yeniden üretmemek büyük fark yapar.)

var painter: Callable


func _init(p_painter := Callable()) -> void:
	painter = p_painter
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	if painter.is_valid():
		painter.call(self, size)
