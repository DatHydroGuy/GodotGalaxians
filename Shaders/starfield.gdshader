shader_type canvas_item;

uniform vec2 resolution = vec2(750.0, 1200.0);
uniform sampler2D noise_texture: filter_nearest, repeat_enable;
uniform float density: hint_range(1.0, 100.0, 0.1) = 40.0;
uniform float speed_x: hint_range(-100.0, 100.0, 0.1) = 0.0;
uniform float speed_y: hint_range(-100.0, 100.0, 0.1) = -10.0;
uniform float layers: hint_range(1.0, 10.0, 1.0) = 3.0;

void fragment() {
	vec2 uv = UV;
	uv.x *= resolution.x / resolution.y;	// correct for aspect ratio
	vec2 speed = TIME * vec2(speed_x, speed_y) * 0.01;
	float stars_col = 0.0;
	for (float i = 0.0; i < layers; i += 1.0)
	{
		float shift = i * 0.2;
		float brightness = 1.0 - i * 0.6;
		stars_col += step(0.2, pow(texture(noise_texture, uv + shift + speed * (1.0 - i * 0.3)).r, density)) * brightness;
	}
	COLOR = vec4(vec3(stars_col), 1.0);
}
