shader_type canvas_item;
// Resmin üst kenarını yumuşakça saydamlaştırır: katman aşağı kayınca düz bir kesik çizgi görünmesin.
// fade_height: resim yüksekliğinin oranı (0.35 = üstteki %35).
uniform float fade_height : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	COLOR.a *= smoothstep(0.0, fade_height, UV.y);
}
