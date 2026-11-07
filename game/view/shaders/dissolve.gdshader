shader_type canvas_item;
// 잡귀 소멸: 화면 좌표 기반 값 노이즈로 조각조각 흩어지며 사라진다. 가장자리는 차가운 빛.
// 화면 좌표(FRAGCOORD)를 쓰므로 그림(Sprite2D)이든 임시 색 네모(Panel)든 같은 셰이더로 동작한다.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(0.72, 0.65, 1.0, 1.0);
uniform float edge_width = 0.08;
uniform float noise_scale = 0.08;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 c = COLOR;
	float n = value_noise(FRAGCOORD.xy * noise_scale) * 0.7 + value_noise(FRAGCOORD.xy * noise_scale * 2.7) * 0.3;
	if (n < progress) {
		discard;
	}
	if (n < progress + edge_width && progress > 0.0) {
		c.rgb = mix(c.rgb, edge_color.rgb, 0.85);
	}
	COLOR = c;
}
