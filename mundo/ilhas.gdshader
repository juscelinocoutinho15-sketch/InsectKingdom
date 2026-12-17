shader_type canvas_item;

uniform float tempo;
uniform float fase;
uniform int tipo;
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float t = tempo+fase;
	vec4 cor = COLOR;
	if (tipo==3) {
		// A máscara fica dentro da borda de pedra, em coordenadas do atlas.
		vec2 q = (p-vec2(271.,494.))/vec2(99.,29.);
		float agua = 1.-smoothstep(.78,1.,length(q));
		float onda = sin(p.y*.71-t*2.6+sin(p.x*.095+t))+.62*sin(p.y*1.14+t*1.5+p.x*.045);
		vec2 desvio = vec2(1.7*onda,1.25*cos(onda+t*1.4+p.x*.07));
		vec3 reflexo = texture(TEXTURE,UV+desvio*TEXTURE_PIXEL_SIZE).rgb;
		float ciclo = fract(t*.39);
		float raio = length((q-vec2(.22*sin(floor(t*.39)*3.),-.08)) * vec2(1.,.65));
		float anel = 1.-smoothstep(.008,.046,abs(raio-ciclo*.87));
		reflexo += vec3(.38,.76,.92)*(anel*(1.-ciclo)*.65+.36*smoothstep(1.2,1.61,onda));
		cor.rgb = mix(cor.rgb,reflexo,agua);
	}
	float brilho = smoothstep(.15,.47,cor.r-cor.g)*smoothstep(.33,.75,cor.b);
	cor.rgb += vec3(.19,.055,.18)*brilho*(.52+.48*sin(t*1.6+p.x*.016));
	COLOR = cor;
}
