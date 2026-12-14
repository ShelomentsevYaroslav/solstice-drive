shader_type spatial;
render_mode cull_disabled;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grit(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise_at(vec2 p) {
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	vec2 q = floor(p);
	return mix(mix(grit(q), grit(q + vec2(1.,0.)), f.x),
	           mix(grit(q + vec2(0.,1.)), grit(q + 1.), f.x), f.y);
}

void fragment() {
	vec2 p = world.xz;
	float d = length(vec2(p.x-92., max(0., abs(p.y)-125.)))-92.;
	float strip = 1.0 - smoothstep(0.12,0.51,abs(abs(d)-0.85));
	float lanes = abs(abs(d)-4.5);
	strip += 0.48*(1.0-smoothstep(0.12,0.52,abs(lanes-0.85)));
	float dust = noise_at(p*0.49)*0.20 + noise_at(p*3.1)*0.13;
	float grain = noise_at(p*59.) - 0.5;
	float near_fade = 1.0-smoothstep(5.,31.,length(CAMERA_POSITION_WORLD-world));
	float seam = 0.08*(1.-smoothstep(0.,0.035,abs(abs(d)-2.38)));
	float line = noise_at(vec2(d*10., (p.x+p.y)*0.15));
	vec3 base = vec3(0.071,0.085,0.105) * (0.75+dust + grain*0.37*near_fade - strip*(0.1+line*0.16) - seam);
	ALBEDO = OUTPUT_IS_SRGB ? pow(base,vec3(0.4545)) : base;
	ROUGHNESS = 0.87 - strip*0.18 + grain*0.1;
	SPECULAR = 0.22;
}
