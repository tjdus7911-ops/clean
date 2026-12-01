shader_type spatial;
// Trace that is invisible to the naked eye and fluoresces only inside the UV flashlight cone.
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
uniform sampler2D trace_tex : filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.55, 0.38, 1.0);
uniform float strength = 1.6;
global uniform vec3 uv_light_pos;
global uniform vec3 uv_light_dir;
global uniform float uv_light_on;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = wpos - uv_light_pos;
	float dist = length(d);
	float c = dot(d / max(dist, 0.001), normalize(uv_light_dir));
	float lit = uv_light_on * smoothstep(0.86, 0.97, c) * clamp(1.0 - dist / 6.0, 0.0, 1.0);
	float a = texture(trace_tex, UV).a;
	ALBEDO = color * a * lit * strength;
}
