shader_type canvas_item;

uniform sampler2D screen_texture: hint_screen_texture, filter_linear_mipmap, repeat_disable;

uniform float lod: hint_range(0.0, 5) = 0.0;

uniform float wobble_intensity;
uniform sampler2D wobble_noise: repeat_enable;
uniform float wobble_speed;

void fragment(){
	vec2 uv = UV;
	uv -= vec2(0.5);
	uv *= 2.0;
	vec2 noise_uv = SCREEN_UV;
	noise_uv.y *= (9.0 / 16.0);
	noise_uv += vec2(1.0, 1.0) * TIME * wobble_speed;
	float noise = texture(wobble_noise, noise_uv).r;
	noise = clamp(noise, 0.0, 1.0);
	noise *= wobble_intensity;
	
	vec2 offset = uv * noise;
	
	vec4 color = texture(screen_texture, SCREEN_UV - offset, lod);
	COLOR = color;
}