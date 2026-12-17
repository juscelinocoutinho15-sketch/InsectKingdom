shader_type canvas_item;

uniform float angulo = 0.0;
uniform vec2 origem = vec2(70.0,53.0);

void fragment() {
	// Coordenadas na pose atual, antes do espelhamento do sprite.
	vec2 p = UV / TEXTURE_PIXEL_SIZE - origem;
	vec2 centro = p.x < 136.0 ? vec2(109.0,36.0) : vec2(163.0,38.0);
	vec2 raio = p - centro;
	float mascara = 1.0 - smoothstep(14.0,17.0,length(raio));
	float c = cos(angulo);
	float s = sin(angulo);
	mat2 giro = mat2(vec2(c,s),vec2(-s,c));
	vec2 uv_lente = UV + (giro * raio - raio) * TEXTURE_PIXEL_SIZE;
	// Mantém a filtragem nas bordas transparentes e recupera o contraste
	// dos traços internos que se perde ao reduzir a folha de sprites.
	vec4 corpo = texture(TEXTURE,UV,-0.60);
	vec4 lente = texture(TEXTURE,uv_lente,-0.60);
	vec4 detalhe = mix(corpo,lente,mascara);
	vec4 suave = texture(TEXTURE,UV,0.85);
	float interior = smoothstep(0.65,0.98,suave.a);
	vec3 contraste = clamp(detalhe.rgb-suave.rgb,vec3(-0.19),vec3(0.19));
	detalhe.rgb += contraste * (0.48 * interior * (1.0-mascara));
	COLOR = vec4(detalhe.rgb,mix(COLOR.a,detalhe.a,0.55));
}
