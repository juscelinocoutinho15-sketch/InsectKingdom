shader_type canvas_item;

uniform sampler2D oeste : source_color, filter_linear;
uniform float abertura = 0.0;
uniform sampler2D mural : source_color, filter_linear;
uniform sampler2D fundo_detalhado : source_color, filter_linear_mipmap;

// Coordenadas em pixels da pintura original. Preserva a textura dos recortes de profundidade.
float area(vec2 p, vec2 centro, vec2 metade, float margem) {
	vec2 d = abs(p - centro) - metade;
	return 1.0 - smoothstep(0.0, margem, max(d.x,d.y));
}

varying float opacidade;

void vertex() {
	opacidade = COLOR.a;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 fundo = texture(fundo_detalhado, UV);
	// A nova ala usa a mesma escala do cenário. Mantém o herói e os
	// vaga-lumes da captura fora da pintura estática.
	if (p.x < 1105.0 && p.y < 350.0) {
		vec2 foto = p*1.044 + vec2(0.0,2.5);
		// Recompõe a parede com os tijolos contíguos no lugar dos tubos.
		float tubos = area(foto,vec2(473,120),vec2(48,35),5.0);
		vec2 tijolos = vec2(foto.x+115.0,foto.y);
		vec4 ala = mix(texture(oeste,foto/vec2(1335,768)),
			texture(oeste,tijolos/vec2(1335,768)),tubos);
		float limite = 329.0 - 91.0*smoothstep(400.0,493.0,p.x);
		limite += 30.0*smoothstep(618.0,685.0,p.x);
		float peso = (1.0-smoothstep(limite,limite+16.0,p.y))
			*(1.0-smoothstep(1090.0,1105.0,p.x));
		fundo = mix(fundo,ala,peso);
	}
	float pedra = area(p,vec2(657,465),vec2(34,19),8.0);
	fundo = mix(fundo,texture(fundo_detalhado,(p-vec2(0,76))*TEXTURE_PIXEL_SIZE),pedra);
	if (p.x > 1090.0) {
		// Piso livre sob as antigas pedras, luminária e fungos.
		float piso = max(area(p,vec2(1426,228),vec2(36,23),9.0),
			area(p,vec2(1911,270),vec2(33,20),10.0));
		piso = max(piso,area(p,vec2(1959,475),vec2(30,18),7.0));
		piso = max(piso,area(p,vec2(1228,242),vec2(115,29),7.0));
		vec2 abaixo = vec2(p.x, p.y + (p.y > 420.0 ? -104.0 : 102.0));
		fundo = mix(fundo,texture(fundo_detalhado,abaixo*TEXTURE_PIXEL_SIZE),piso);
		// Contorno da base do microscópio e da parede de vidro.
		float topo = 212.0 - clamp((p.x-1990.0)*0.45,0.0,13.0);
		float parede = 2086.0 + (p.y-200.0)*0.22;
		float livre = smoothstep(1960.0,1975.0,p.x)*smoothstep(topo-2.0,topo+2.0,p.y)
			*(1.0-smoothstep(parede-2.0,parede+2.0,p.x))*(1.0-smoothstep(295.0,310.0,p.y));
		fundo = mix(fundo,texture(fundo_detalhado,(p+vec2(-100.0,123.0))*TEXTURE_PIXEL_SIZE),livre);
		// Mostra apenas o mural da montagem, sem o herói nem os vaga-lumes da captura.
		vec2 foto = (p - vec2(896.0,-2.0))/vec2(0.946,0.945);
		float luz = area(p,vec2(1640.0,198.0),vec2(33.0,47.0),9.0);
		vec2 limpo = vec2(p.x-151.0,p.y+117.0);
		vec4 chao = texture(fundo_detalhado,limpo*TEXTURE_PIXEL_SIZE);
		chao.rgb += mix(vec3(-0.018,-0.008,-0.027),vec3(0.033,0.010,-0.019),smoothstep(155.0,217.0,p.y));
		vec4 base = texture(fundo_detalhado,(p-vec2(45.0,0.0))*TEXTURE_PIXEL_SIZE);
		float borda = area(p,vec2(1640.0,148.0),vec2(14.0,6.0),3.0);
		fundo = mix(fundo,base,borda);
		luz *= smoothstep(148.0,153.0,p.y);
		fundo = mix(fundo,chao,luz);
		float painel = area(p,vec2(1249.0,103.0),vec2(141.0,108.0),8.0);
		fundo = mix(fundo,texture(mural,foto/vec2(1337.0,768.0)),painel);
	}
	// O painel central desliza para dentro do piso, mantendo o marco intacto.
	float dx = abs(p.x-1083.5);
	if (abertura>0. && dx<41. && p.y>=634. && p.y<695. && dx<24.+p.y-634.) {
		float y = p.y-66.*abertura;
		if (y>634. && dx<24.+y-634.) {
			fundo = texture(fundo_detalhado,vec2(p.x,y)*TEXTURE_PIXEL_SIZE);
		} else {
			// Só a moldura e o painel ficam à frente dos personagens.
			if (opacidade<0.99) discard;
			vec3 piso = texture(fundo_detalhado,(p-vec2(0.,300.))*TEXTURE_PIXEL_SIZE).rgb;
			float borda = smoothstep(28.,41.,dx);
			float luz = smoothstep(637.,670.,p.y)*(1.-smoothstep(684.,695.,p.y));
			fundo = vec4(piso*(.68+.38*luz-.2*borda)+vec3(.19,.075,.01)*borda*luz,1.);
		}
	}
	COLOR = vec4(fundo.rgb,fundo.a*opacidade);
}



