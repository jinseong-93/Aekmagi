shader_type canvas_item;
// 화면 가장자리를 살짝 어둡게(시선이 가운데 마당으로). 2026-11-09 화면 생기. 값은 layout.json vignette.
uniform vec4 tint : source_color = vec4(0.08, 0.04, 0.06, 1.0);
uniform float inner = 0.55;   // 가운데에서 이만큼(0~1.4)까지는 그대로
uniform float outer = 1.05;   // 여기서 가장 어두움
uniform float strength = 0.5;
uniform vec2 aspect = vec2(1.78, 1.0);   // 남김(설정 호환) — 가로세로 각각 0~1로 재서 화면 비율과 상관없이 같은 모양

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;   // 가운데 0, 가장자리 ±1
	float d = length(p);
	COLOR = vec4(tint.rgb, smoothstep(inner, outer, d) * strength);
}
