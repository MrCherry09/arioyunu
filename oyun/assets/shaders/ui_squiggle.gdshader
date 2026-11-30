/*
UI Squiggle: boiling, hand-drawn-looking lines for menus and HUD.

Adapted from "Squigglevision" by tentabrobpy (CC0): https://godotshaders.com/shader/squigglevision/
The original distorts one sprite's own texture. Flat UI panels have no texture to distort, so this
version is the screen-space variant the author suggests: it is put on a CanvasGroup that holds a whole
UI, and it re-reads what that group drew, displaced by a noise field that changes `fps` times a second.
Setup and the settings toggle live in scripts/ui/squiggle.gd.
*/
shader_type canvas_item;

group_uniforms Squiggle;
/** How far pixels are pushed, in screen pixels. */
uniform float strength = 1.6;
/** Squiggle frames per second. */
uniform float fps = 8.0;
/** Noise texture scale: bigger = larger, slower waves. */
uniform float scale = 1.0;
uniform sampler2D noise : filter_linear, repeat_enable;
group_uniforms;

uniform sampler2D group_tex : hint_screen_texture, filter_linear, repeat_disable;

// Irrational constants so every frame's squiggle is different
#define offset_multiplier vec2(PI, E)

void fragment() {
	vec2 px = SCREEN_UV / SCREEN_PIXEL_SIZE;
	vec2 noise_uv = px / (vec2(textureSize(noise, 0)) * scale);
	vec2 noise_offset = vec2(floor(TIME * fps)) * offset_multiplier;
	float a = texture(noise, noise_uv + noise_offset).r * 4.0 * PI;
	vec2 dir = vec2(cos(a), sin(a));
	COLOR = texture(group_tex, SCREEN_UV + dir * strength * SCREEN_PIXEL_SIZE);
}
