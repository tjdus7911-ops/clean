shader_type spatial;
// Dirt layer with a per-pixel cleaning mask (R = remaining dirt, G = wetness).
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D stain_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform float opacity = 1.0;
uniform float uv_glow = 0.0;
uniform vec3 glow_color : source_color = vec3(0.55, 0.35, 1.0);
global uniform vec3 uv_light_pos;
global uniform vec3 uv_light_dir;
global uniform float uv_light_on;
varying vec3 wpos;

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float uv_lit(vec3 p) {
	vec3 d = p - uv_light_pos;
	float dist = length(d);
	float c = dot(d / max(dist, 0.001), normalize(uv_light_dir));
	return uv_light_on * smoothstep(0.86, 0.97, c) * clamp(1.0 - dist / 6.0, 0.0, 1.0);
}

void fragment() {
	vec4 s = texture(stain_tex, UV);
	vec2 m = texture(mask_tex, UV).rg;
	float a = s.a * m.r * opacity;
	float wet = m.g;
	ALBEDO = mix(s.rgb, s.rgb * 0.6, wet);
	float wa = wet * 0.32;
	ALPHA = clamp(a + wa * (1.0 - a), 0.0, 1.0);
	ROUGHNESS = mix(0.9, 0.08, wet);
	SPECULAR = mix(0.25, 0.9, wet);
	if (uv_glow > 0.0) {
		EMISSION = glow_color * a * uv_lit(wpos) * uv_glow * 3.0;
	}
}
