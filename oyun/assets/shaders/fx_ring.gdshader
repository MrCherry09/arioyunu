shader_type canvas_item;
render_mode blend_add;
// Genişleyen halka (şok dalgası / sıçrama halkası). Piksel ızgarasına oturur: kalın çekirdek + soluk hale.
// Ekranı okumaz (hint_screen_texture yok): web'de de ucuz. 2x2 beyaz bir Sprite2D üstünde kullanılır (bkz. Fx.ring).
uniform vec4 color : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;     // 0 = başlangıç, 1 = söndü
uniform float thickness : hint_range(0.02, 0.6) = 0.16;
uniform float squash : hint_range(0.1, 1.0) = 1.0;       // dikey basıklık: yerde yassı halka
uniform float pixels = 28.0;                             // ızgara: karenin kaç "piksel" olduğu
uniform float intensity : hint_range(0.0, 3.0) = 1.0;

void fragment() {
	vec2 uv = (floor(UV * pixels) + 0.5) / pixels;
	vec2 p = (uv - 0.5) * 2.0;
	p.y /= squash;
	float d = length(p);
	float e = 1.0 - pow(1.0 - progress, 2.6);            // hızlı başlar, yavaşlar
	float r = mix(0.12, 0.96, e);
	float w = thickness * (1.0 - 0.75 * progress);
	float band = abs(d - r + w * 0.5) / max(w, 0.001);   // 0 = halkanın tam ortası
	float core = 1.0 - step(0.45, band);
	float halo = (1.0 - step(1.0, band)) * 0.45;
	float a = max(core, halo) * (1.0 - progress * progress);
	COLOR = vec4(color.rgb * intensity, a * color.a);
}
