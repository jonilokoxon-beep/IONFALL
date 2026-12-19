shader_type spatial;
// Triplanar sedimentary rock and sand for RED CANYON: banded strata by world
// height, grain by position, and a dusty sand cap on upward faces. Colour
// only, no textures, one cheap fragment shader (Mobile renderer friendly).

uniform vec3 color_a : source_color = vec3(0.52, 0.26, 0.14);
uniform vec3 color_b : source_color = vec3(0.74, 0.40, 0.21);
uniform vec3 color_c : source_color = vec3(0.36, 0.17, 0.10);
uniform vec3 sand_cap : source_color = vec3(0.74, 0.52, 0.30);
uniform float banding = 1.0;
uniform float grain_scale = 1.0;
uniform float cap_amount = 0.4;

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv = world_pos.xz;
	if (n.y < 0.7) {
		uv = n.x > n.z ? world_pos.zy : world_pos.xy;
	}
	float wobble = vnoise(uv * 0.07 * grain_scale) * 2.0;
	float strata = vnoise(vec2(world_pos.y * 0.9 + wobble, 3.7)) * 0.6
			+ vnoise(vec2(world_pos.y * 3.1 + wobble * 2.0, 8.1)) * 0.4;
	float grain = vnoise(uv * 0.9 * grain_scale) * 0.5 + vnoise(uv * 3.7 * grain_scale) * 0.5;
	vec3 col = mix(color_a, color_b, mix(0.5, strata, banding));
	col = mix(col, color_c, smoothstep(0.55, 0.95, grain) * 0.55);
	col *= 0.82 + 0.36 * grain;
	// Large-scale patches of lighter and darker rock, and a cooler shade low
	// down, so long cliff faces never read as one flat colour.
	float macro = vnoise(world_pos.xz * 0.022 + vec2(world_pos.y * 0.03, 5.0));
	col *= 0.78 + 0.44 * macro;
	col = mix(col, col * vec3(0.78, 0.66, 0.72), clamp(1.0 - world_pos.y * 0.08, 0.0, 1.0) * 0.35 * banding);
	float up = smoothstep(0.75, 0.95, world_normal.y);
	col = mix(col, sand_cap * (0.85 + 0.3 * grain), up * cap_amount);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}
