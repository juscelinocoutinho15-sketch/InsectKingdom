shader_type canvas_item;
uniform vec4 tom : source_color = vec4(0.4,0.9,0.1,1.0);
uniform float brilho = 0.0;
uniform int humor = -1;
uniform vec2 olhar = vec2(0.0);
uniform float sorriso = 0.0;
uniform float piscar = 0.0;
uniform bool imerso = false;
uniform bool eclodido = false;
uniform bool parado = true;
uniform vec4 encaixe = vec4(0.);
uniform int cabeca = 0;
uniform vec4 peca = vec4(0.,0.,1.,1.);
uniform float passo_quadro = 512.0;
uniform float margem_quadro = 0.0;
varying vec2 local_pet;

vec2 coordenada_quadro(vec2 pixel) {
	return mod(pixel,passo_quadro)-vec2(margem_quadro);
}

void vertex() {
	local_pet = VERTEX;
}

// Distância à fissura, com espessura variável até a ponta de cada ramo.
float trinca(vec2 p, vec3 a, vec3 b) {
	vec2 v = b.xy-a.xy;
	float t = clamp(dot(p-a.xy,v)/dot(v,v),0.,1.);
	return length(p-a.xy-t*v)-mix(a.z,b.z,t);
}

float fissuras(vec2 p) {
	vec3 eixo[10] = {vec3(53,-2,1.6),vec3(50,12,2.3),vec3(37,21,3.1),
		vec3(32,34,3.5),vec3(40,49,3.7),vec3(35,71,3.1),
		vec3(22,83,2.7),vec3(29,87,2.4),vec3(51,91,1.6),vec3(69,92,0.1)};
	vec3 lado[6] = {vec3(-2,50,1.4),vec3(20,35,2.7),eixo[3],eixo[4],
		vec3(63,50,2.2),vec3(72,45,0.1)};
	vec3 base[6] = {vec3(-1,73,1.3),vec3(10,75,2.3),vec3(25,103,2.6),
		vec3(22,108,2.2),vec3(45,117,1.7),vec3(41,126,0.1)};
	float d = 100.;
	for(int i=1;i<10;i++) d = min(d,trinca(p,eixo[i-1],eixo[i]));
	for(int i=1;i<6;i++) {
		d = min(d,trinca(p,lado[i-1],lado[i]));
		d = min(d,trinca(p,base[i-1],base[i]));
	}
	d = min(d,trinca(p,lado[1],vec3(22,15,0.2)));
	d = min(d,trinca(p,eixo[2],vec3(32,6,0.1)));
	d = min(d,trinca(p,base[2],vec3(48,98,0.3)));
	return d;
}

void fragment(){
	vec2 uv = UV;
	if (humor>=0 && parado) {
		vec2 p = coordenada_quadro(UV/TEXTURE_PIXEL_SIZE);
		float x = humor%3==0 ? 275.0 : (humor%3==1 ? 256.0 : 246.0);
		vec2 olho = p-vec2(x,237.0);
		float pupila = 1.0-smoothstep(70.,93.,length(olho));
		if (humor==1 || humor==3) pupila *= smoothstep(9.,30.,olho.y);
		uv -= olhar*pupila*TEXTURE_PIXEL_SIZE;
		vec2 boca = (p-vec2(x,humor==5 ? 355. : 371.))/vec2(114.,53.);
		float labio = 1.0-smoothstep(0.33,1.,length(boca));
		uv.y += sorriso*labio*TEXTURE_PIXEL_SIZE.y;
	}
	vec4 a = texture(TEXTURE,uv,-0.42);
	// Pálpebra no retrato. Preserva o contorno do olho e o restante do rosto.
	if (piscar > 0.0 && humor >= 0) {
		vec2 centro[6] = {vec2(279,237),vec2(256,242),vec2(249,235),
			vec2(280,252),vec2(255,246),vec2(242,236)};
		vec2 raio[6] = {vec2(96,91),vec2(96,90),vec2(94,90),
			vec2(93,79),vec2(90,87),vec2(93,88)};
		vec2 q = (coordenada_quadro(UV/TEXTURE_PIXEL_SIZE)-centro[humor])/raio[humor];
		float r = length(q);
		float curva = q.x*q.x*0.14;
		float abertura = (humor==1 || humor==3) ? 0.03 : -1.05;
		float linha = q.y - mix(abertura,0.21-curva,piscar);
		float mascara = (1.0-smoothstep(0.96,1.02,r))*smoothstep(0.,0.14,piscar);
		if (humor==5) mascara *= 1.0-smoothstep(0.77,0.87,q.y+0.53*abs(q.x));
		float tampa = max(1.0-smoothstep(-0.02,0.02,linha),smoothstep(0.55,0.98,piscar));
		vec3 gel = mix(vec3(0.56,0.96,0.02),vec3(0.20,0.60,0.01),0.72*r*r+0.14*q.y);
		a.rgb = mix(a.rgb,gel,mascara*tampa);
		a.rgb = mix(a.rgb,vec3(0.07,0.16,0.015),mascara*(1.0-smoothstep(0.035,0.075,abs(linha))));
	}
	// Preserva o branco do olho, o contorno, os dentes e a língua.
	float verde = min(a.g-a.b, a.g-a.r+0.19);
	float peso = smoothstep(0.015,0.16,verde)*smoothstep(-0.04,0.05,a.g-a.r+0.04);
	float luz = a.g*0.88+a.r*0.12;
	vec3 sombra = tom.rgb*vec3(0.22,0.15,0.29);
	vec3 cor = mix(sombra,tom.rgb,smoothstep(0.14,0.89,luz));
	cor *= smoothstep(-0.04,0.32,luz);
	cor = mix(cor,vec3(1.0,0.97,0.91),smoothstep(0.87,1.0,luz)*0.44);
	cor = mix(cor,vec3(1.),smoothstep(0.12,0.99,a.b)*0.85);
	COLOR = vec4(mix(a.rgb,cor,peso)+brilho*vec3(0.45,0.4,0.25),a.a);
	if (encaixe.z > 0.) {
		// As tiaras deixam o centro da franja livre atrás do arco.
		vec2 q = (local_pet-peca.xy)/peca.zw;
		float x = abs(q.x)/encaixe.z;
		float borda = encaixe.x+encaixe.y*min(x*x,1.);
		float lateral = max(0.,abs(q.x)-encaixe.z);
		float recorte = borda + smoothstep(0.,55.,lateral)*21.;
		if (cabeca==4) {
			// A aba da cartola sobe nas pontas. Oculta o tufo lateral
			// antes que ele reapareça na fresta entre a aba e a cabeça.
			recorte = borda + 25.*smoothstep(.81,1.09,x);
		}
		float aa = max(1.,0.5*fwidth(q.y));
		float coberto = cabeca<=2 ? smoothstep(.44,.58,x) : 1.;
		COLOR.a *= mix(1.,smoothstep(-aa,aa,q.y-recorte),coberto);
		float contorno = smoothstep(3.,10.,lateral)*(1.-smoothstep(1.,5.,q.y-recorte));
		COLOR.rgb = mix(COLOR.rgb,vec3(.16,.065,.17),contorno);
		float contato = max(0.,q.y-borda-encaixe.w);
		float sombra_faixa = (1.-smoothstep(0.,21.,contato))*(1.-smoothstep(.86,1.12,x))*smoothstep(-6.,0.,q.y-borda);
		COLOR.rgb *= mix(vec3(1.),vec3(.72,.63,.78),sombra_faixa);
	}
	if (imerso) {
		vec2 p = mod(UV/TEXTURE_PIXEL_SIZE,512.0)/512.0;
		if (eclodido) {
			// Relevo na superfície da casca, preservando a silhueta e as manchas.
			vec2 ponto = (p-vec2(0.30,0.23))*vec2(235.,239.);
			float aa = max(0.7,0.56*fwidth(ponto.x));
			float d = fissuras(ponto);
			float reflexo = fissuras(ponto-vec2(2.8,2.2));
			COLOR.rgb = mix(COLOR.rgb,vec3(1.,0.85,0.54),0.62*(1.-smoothstep(-aa,aa,reflexo)));
			COLOR.rgb = mix(COLOR.rgb,vec3(0.095,0.025,0.055),1.-smoothstep(-aa,aa,d));
		}
		// Luz que atravessa o líquido e se concentra no fundo do cilindro.
		float fundo = smoothstep(0.48,0.83,p.y);
		float borda = smoothstep(0.14,0.25,abs(p.x-0.53));
		vec3 mel = vec3(1.0,0.57,0.09);
		COLOR.rgb = mix(COLOR.rgb,mel,0.14+0.26*fundo+0.14*borda);
		COLOR.rgb += vec3(0.24,0.14,0.025)*fundo;
		COLOR.a *= 0.91;
	}
}
