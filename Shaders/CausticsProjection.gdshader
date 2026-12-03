shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec4 waves[6];
uniform float amplitude;
uniform float wave_number;
uniform float phase;
uniform float depth;
uniform float sun;
uniform float water_index = 1.333;
uniform vec3 channel = vec3(1.0);
uniform float target_size = 512.0;

varying vec2 source_point;
varying float incident_weight;

void vertex() {
	// The source grid is defined on the wave surface. In oblique sunlight,
	// the Jacobian to a horizontal launch plane corrects the incident flux.
	// Every wavelength samples the same patch of the water surface.
	float shift = -depth * tan(asin(sin(sun) / 1.333));
	vec2 point = VERTEX + vec2(shift, 0.0);
	float height = 0.0;
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 6; i++) {
		vec4 wave = waves[i];
		float argument = wave_number * dot(wave.xy, point) + wave.w * phase;
		height += wave.z * sin(argument);
		slope += wave.z * cos(argument) * wave.xy;
	}
	height *= amplitude;
	slope *= amplitude * wave_number;
	vec3 normal = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 direction = refract(vec3(sin(sun), -cos(sun), 0.0), normal, 1.0 / water_index);
	vec2 receiver = point + direction.xz * ((-depth - height) / direction.y);
	source_point = point;
	incident_weight = max(0.0, 1.0 + slope.x * tan(sun));
	VERTEX = (receiver / 4.0 + 0.5) * target_size;
}

void fragment() {
	// Area of the source that maps to one floor pixel. Each overlapping
	// projected triangle contributes light to the same receiving surface.
	vec2 dx = dFdx(source_point);
	vec2 dy = dFdy(source_point);
	float density = abs(dx.x * dy.y - dx.y * dy.x) * pow(target_size / 4.0, 2.0);
	COLOR = vec4(channel * min(density * incident_weight, 12.0) / 12.0, 1.0);
}
