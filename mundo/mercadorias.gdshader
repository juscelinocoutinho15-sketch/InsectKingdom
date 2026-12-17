shader_type canvas_item;

uniform vec2 chama;
uniform float fase;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float t = TIME + fase;
	float luz = sin(4.0*t)*.09 + sin(9.3*t)*.06 + sin(17.0*t)*.03;
	COLOR.rgb *= vec3(.97,.91,.94);
	COLOR.rgb += vec3(1.,.58,.19)*(.08+luz)*(1.-smoothstep(12.,108.,distance(p,chama)));
}
