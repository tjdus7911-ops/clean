shader_type spatial;
// Bare plaster revealed behind the wallpaper. The long-fingered prints slowly push outward,
// as if pressed from inside the wall (`press` animates, 0 when the anomaly is contained).
render_mode cull_back, diffuse_burley;
uniform sampler2D plaster_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaster_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D stain_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform vec3 axis_u = vec3(0.0, 0.0, -1.0);
uniform float press = 1.0;
uniform float t_offset = 0.0;
global uniform vec3 uv_light_pos;
global uniform vec3 uv_light_dir;
global uniform float uv_light_on;
varying vec3 wrest;
varying vec3 wpos;

void vertex() {
	wrest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = textureLod(stain_tex, UV, 3.0).a * textureLod(mask_tex, UV, 0.0).r;
	float wave = 0.5 + 0.5 * sin(TIME * 1.3 + t_offset + UV.y * 3.0);
	VERTEX.y += s * press * wave * 0.022;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wuv = vec2(dot(wrest, axis_u), 1.0 - wrest.y) * 0.8;
	vec3 base = texture(plaster_tex, wuv).rgb * vec3(0.95, 0.93, 0.88);
	vec4 s = texture(stain_tex, UV);
	vec2 m = texture(mask_tex, UV).rg;
	float a = s.a * m.r;
	ALBEDO = mix(base, s.rgb, a) * (1.0 - m.g * 0.25);
	NORMAL_MAP = texture(plaster_nrm, wuv).rgb;
	ROUGHNESS = mix(0.9, 0.2, m.g);
	vec3 d = wpos - uv_light_pos;
	float dist = length(d);
	float c = dot(d / max(dist, 0.001), normalize(uv_light_dir));
	float lit = uv_light_on * smoothstep(0.86, 0.97, c) * clamp(1.0 - dist / 6.0, 0.0, 1.0);
	EMISSION = vec3(0.55, 0.35, 1.0) * a * lit * 2.5;
}
