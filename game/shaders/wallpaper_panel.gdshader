shader_type spatial;
// Removable wallpaper sheet: world-aligned wallpaper texture (matches the wall), stain overlay,
// and a curl deformation driven by `peel` (0 = attached, 1 = fully peeled from top to bottom).
render_mode cull_disabled, diffuse_burley;
uniform sampler2D paper_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D paper_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D stain_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform vec3 axis_u = vec3(0.0, 0.0, -1.0);
uniform float height = 2.2;
uniform float peel = 0.0;
uniform float curl_radius = 0.09;
uniform float uv_glow = 0.0;
global uniform vec3 uv_light_pos;
global uniform vec3 uv_light_dir;
global uniform float uv_light_on;
varying vec3 wrest;
varying vec3 wpos;

void vertex() {
	wrest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// local: x = along wall, y = out of wall (normal), z = down (UV.y increases downward)
	float v = UV.y;
	if (v < peel) {
		float d = (peel - v) * height;          // metres of sheet above the hinge line
		float th = min(d / curl_radius, 2.4);
		float rest = max(0.0, d - 2.4 * curl_radius);
		float zh = (peel - 0.5) * height;        // hinge z (local, down positive)
		float up = curl_radius * sin(th) + rest * cos(2.4) * -1.0;
		float out_ = curl_radius * (1.0 - cos(th)) + rest * sin(2.4);
		VERTEX.z = zh - up;
		VERTEX.y += out_ + 0.004 * sin(UV.x * 31.0 + v * 17.0) * step(0.001, d);
		VERTEX.x += 0.01 * sin(v * 23.0) * (d / height);
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wuv = vec2(dot(wrest, axis_u), 1.0 - wrest.y);
	vec3 paper = texture(paper_tex, wuv).rgb;
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.86, 0.84, 0.78) * (0.85 + 0.15 * texture(paper_tex, wuv * 3.0).r);
		ROUGHNESS = 0.95;
		NORMAL = -NORMAL;
	} else {
		vec4 s = texture(stain_tex, UV);
		vec2 m = texture(mask_tex, UV).rg;
		float a = s.a * m.r;
		ALBEDO = mix(paper, s.rgb, a) * (1.0 - m.g * 0.25);
		NORMAL_MAP = texture(paper_nrm, wuv).rgb;
		ROUGHNESS = mix(0.85, 0.15, m.g);
		if (uv_glow > 0.0) {
			vec3 d = wpos - uv_light_pos;
			float dist = length(d);
			float c = dot(d / max(dist, 0.001), normalize(uv_light_dir));
			float lit = uv_light_on * smoothstep(0.86, 0.97, c) * clamp(1.0 - dist / 6.0, 0.0, 1.0);
			EMISSION = vec3(0.55, 0.35, 1.0) * a * lit * uv_glow * 3.0;
		}
	}
}
