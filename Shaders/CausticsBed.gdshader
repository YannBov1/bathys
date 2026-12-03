shader_type canvas_item;
render_mode unshaded;

uniform sampler2D irradiance : filter_linear, repeat_disable;
uniform float dispersion_strength = 0.0;

float hash2(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = fract(point);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(cell), hash2(cell + vec2(1, 0)), f.x),
		mix(hash2(cell + vec2(0, 1)), hash2(cell + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float spectral = step(0.5, dispersion_strength);
	vec2 px = mix(0.75, 1.5, spectral) / vec2(textureSize(irradiance, 0));
	float center_weight = mix(0.60, 0.40, spectral);
	vec3 intensity = texture(irradiance, UV).rgb * center_weight;
	intensity += (1.0 - center_weight) * 0.25 * (
		texture(irradiance, UV + vec2(px.x, 0.0)).rgb +
		texture(irradiance, UV - vec2(px.x, 0.0)).rgb +
		texture(irradiance, UV + vec2(0.0, px.y)).rgb +
		texture(irradiance, UV - vec2(0.0, px.y)).rgb);
	float brightness = dot(intensity, vec3(0.2126, 0.7152, 0.0722));
	// Keep coincident bands neutral. Boost fringe colour in the ×8 demonstration.
	intensity = max(vec3(0.0), vec3(brightness) + (intensity - brightness) * mix(1.0, 1.55, step(2.0, dispersion_strength)));
	float grain = 0.80 + 0.15 * noise2(UV * 32.0) + 0.10 * noise2(UV * 190.0);
	vec3 ground = vec3(0.045, 0.100, 0.101) * grain;
	vec3 highlights = 1.0 - exp(-5.0 * intensity * grain);
	COLOR = vec4(ground + highlights * vec3(0.91, 0.91, 0.85), 1.0);
}
