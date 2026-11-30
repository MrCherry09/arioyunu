shader_type canvas_item;
// Rüzgar bölgesi: akış yönünde kayan ince çizgiler, piksel ızgarasında; baş parlak, kuyruk solar.
// Ekranı okumaz (hint_screen_texture yok): web'de ucuz. WindZone üstünde bir ColorRect'e takılır.
uniform vec4 color : source_color = vec4(0.85, 0.96, 1.0, 1.0);
uniform vec2 flow = vec2(0.0, -1.0);                  // akış yönü
uniform float speed : hint_range(0.0, 4.0) = 1.0;
uniform vec2 rect_size = vec2(200.0, 400.0);          // bölgenin piksel boyutu
uniform float cell : hint_range(2.0, 16.0) = 6.0;     // çizgi kalınlığı = ızgara hücresi (piksel)
uniform float density : hint_range(0.0, 1.0) = 0.55;  // çizgi taşıyan şeritlerin oranı
uniform float body_alpha : hint_range(0.0, 0.5) = 0.07; // bölgenin hafif dolgusu

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = UV * rect_size;
	vec2 dir = normalize(flow);
	vec2 perp = vec2(-dir.y, dir.x);
	float along = floor(dot(px, dir) / cell) * cell;
	float lane = floor(dot(px, perp) / cell);
	float h = hash(vec2(lane, 3.7));
	float h2 = hash(vec2(lane, 9.1));
	float len = mix(60.0, 170.0, h2);                  // çizgi uzunluğu
	float gap = mix(120.0, 340.0, h);                  // iki çizgi arası
	float period = len + gap;
	float v = speed * mix(170.0, 330.0, h2);
	float pos = mod(along - TIME * v + h * period * 7.0, period);
	float on = step(pos, len) * step(h, density);
	float head = smoothstep(0.0, len, pos);            // 0 kuyruk, 1 baş
	float edge = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x)
			* smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.9, UV.y);
	float a = (on * mix(0.1, 0.75, head) + body_alpha) * edge;
	COLOR = vec4(color.rgb, a * color.a);
}
