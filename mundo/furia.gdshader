shader_type canvas_item;

// Coordenadas do elmo no atlas original, antes do espelhamento.
uniform vec2 elmo;
varying vec4 modulacao;

void vertex() {
	modulacao = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 p = (UV / TEXTURE_PIXEL_SIZE - elmo) / vec2(105., 86.);
	float area = 1.0 - smoothstep(.66, 1., length(p));
	float marfim = smoothstep(.44, .73, base.g) * smoothstep(.32, .57, base.b);
	vec3 rubi = vec3(base.r, base.g*.46, base.b*.44);
	COLOR = vec4(mix(base.rgb, rubi, area*marfim), base.a) * modulacao;
}
