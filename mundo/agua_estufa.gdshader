shader_type canvas_item;

// UV acompanha o espelhamento do próprio fundo. Coordenadas da pintura original.
uniform float tempo = 0.0;
uniform bool estufa = true;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 pixel = TEXTURE_PIXEL_SIZE;
	vec3 cor = COLOR.rgb;
	// Variação da luz nas margens, preservando os contornos das folhas.
	float lateral = min(p.x,1536.-p.x);
	float vertical = min(p.y,1024.-p.y);
	float margem = max(1.-smoothstep(45.,161.,lateral),1.-smoothstep(24.,102.,vertical));
	if (margem>0.) {
		float folhas = smoothstep(-.04,.06,cor.g-cor.b)*smoothstep(-.10,.025,cor.g-cor.r);
		float fase = p.x*.018+p.y*.023;
		float vento = sin(tempo*1.42+fase)+.42*sin(tempo*2.5+fase*1.7);
		cor *= 1.+.055*vento*folhas*margem;
	}
	if (estufa) {
	bool direita = p.x > 768.0;
	vec2 d = p - (direita ? vec2(1282.5,184.0) : vec2(280.5,183.0));
	// Os bocais da pintura estão em alturas diferentes, inclusive ao espelhar.
	float boca = direita ? 120.0 : 104.5;
	if (abs(d.x)<49.0 && p.y > boca-3.0 && d.y < 20.0) {
		// Recupera a textura ao lado do fio estático, sem cobrir a boca do cano.
		float faixa = 1.0-smoothstep(2.8,5.0,abs(d.x));
		vec2 lado = vec2(mix(4.,6.,smoothstep(boca,boca+6.,p.y)),0.);
		vec2 eixo = p-vec2(d.x,0.);
		vec3 fundo = mix(texture(TEXTURE,(eixo-lado)*pixel).rgb,
			texture(TEXTURE,(eixo+lado)*pixel).rgb,smoothstep(-5.,5.,d.x));
		cor = mix(cor,fundo,faixa);
		float raio = length(d*vec2(1.,3.));
		float fase = fract(tempo*(direita ? 1.28 : 1.06)+(direita ? 0.37 : 0.0));
		if (raio<48.) {
			vec3 solo = texture(TEXTURE,(p+vec2(0.,25.))*pixel).rgb;
			float borda = 1.-smoothstep(26.,47.,raio);
			cor = mix(cor,mix(solo,vec3(.15,.20,.23),.55*(1.-smoothstep(15.,42.,raio))),borda);
			// Duas cristas perdem força à medida que a onda se espalha.
			float onda = abs(raio-42.*fase);
			float eco = abs(raio-42.*fase+9.);
			float brilho = (1.-smoothstep(.5,2.4,onda))+.5*(1.-smoothstep(.5,2.,eco));
			cor += vec3(.64,.85,.94)*brilho*(1.-fase)*borda;
			cor += vec3(.65,.83,.9)*(1.-smoothstep(0.,10.,raio))*(1.-smoothstep(.0,.18,fase));
		}
		// A gota cresce, se solta e acelera até tocar a água no fim do ciclo.
		float queda = max(0.,(fase-.47)/.53);
		float tamanho = smoothstep(.0,.45,fase);
		float centro = mix(boca+3.*tamanho,p.y-d.y,queda*queda);
		vec2 gota = vec2(d.x,p.y-centro);
		float r = length(gota/vec2(2.,3.5+2.*queda));
		float alfa = (1.-smoothstep(tamanho-.28,tamanho+.22,r))*smoothstep(boca-1.,boca,p.y)*smoothstep(0.,.12,fase);
		cor = mix(cor,vec3(.53,.80,.88)+.22*r,alfa*.9);
		cor += vec3(.45)*alfa*(1.-smoothstep(.0,1.4,length(gota+vec2(.5,1.))));
	}
	vec2 q = p-vec2(206.,900.);
	if (abs(q.x)<104. && abs(q.y)<60.) {
		// Poça rasa: preservar o reflexo das janelas, sem uma terceira queda.
		float r = length(q*vec2(1.,1.95));
		float movimento = sin(q.y*.64+tempo*1.5)+.6*sin(q.y*.9+tempo*.85+q.x*.07);
		vec2 uv = p+vec2(movimento,.35*movimento)*(1.-smoothstep(53.,99.,r));
		cor = texture(TEXTURE,uv*pixel).rgb;
		float fio = (1.-smoothstep(3.,6.,abs(q.x)))*smoothstep(-53.,-46.,q.y)*(1.-smoothstep(-19.,0.,q.y));
		cor = mix(cor,texture(TEXTURE,(uv+vec2(7.,0.))*pixel).rgb,fio);
		// Interpolar as duas margens sem passar pelos pixels da antiga gota.
		float y = (878.+q.y*.27+movimento)*pixel.y;
		vec3 acima = mix(texture(TEXTURE,vec2(min(uv.x,200.)*pixel.x,y)).rgb,
			texture(TEXTURE,vec2(max(uv.x,212.)*pixel.x,y)).rgb,smoothstep(200.,212.,uv.x));
		vec3 abaixo = texture(TEXTURE,vec2(uv.x,922.+q.y*.27+movimento)*pixel).rgb;
		vec3 reflexo = mix(acima,abaixo,smoothstep(-17.,10.,q.y));
		float centro = 1.-smoothstep(35.,52.,r);
		cor = mix(cor,mix(reflexo,vec3(.18,.23,.24),.46),centro);
		cor += vec3(.08,.07,.05)*smoothstep(.95,1.6,movimento)*centro;
	}
	}
	COLOR.rgb = cor;
}
