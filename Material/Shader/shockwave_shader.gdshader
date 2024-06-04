shader_type canvas_item;

uniform sampler2D screen_texture: hint_screen_texture, filter_nearest, repeat_disable;

uniform float intensity;
uniform float size;
uniform float speed;
uniform float thickness;


void fragment() {
	vec2 uv = UV;
	uv -= vec2(0.5, 0.5);
	uv *= 2.0;
	
	float dist = length(uv);
	
	float rings = dist;
	rings -= TIME * speed;
	rings = sin(rings * 27.0);
	rings -= 1.2;
	rings = smoothstep(0.0, thickness, rings);
	rings = 1.0 - rings;
	//rings -= 0.5;
	rings = max(rings, 0.0);
	
	float mask = dist;
	mask -= size;
	mask = max(mask, 0.0);
	mask = smoothstep(0.0, 0.5, mask);
	
	vec2 screen_uv = SCREEN_UV;
	screen_uv -= uv * rings * intensity;
	screen_uv = mix(screen_uv, SCREEN_UV, mask);
	
	vec4 screen = texture(screen_texture, screen_uv);
	COLOR.rgb = screen.rgb;
	//COLOR.rgb = vec3(rings);
}
