shader_type canvas_item;
void fragment(){
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	p.x = mod(p.x,543.0);
	vec2 d = (p - (p.x < 254.0 ? vec2(200.,118.) : vec2(317.,118.))) / vec2(39.,34.);
	float vidro = 1.0 - smoothstep(0.76,1.,length(d));
	float faixa = p.x + 0.5*(p.y-118.) - mod(TIME+0.3,5.3)*248.;
	float reflexo = 1.0-smoothstep(1.,18.,abs(faixa));
	vec4 nitido = texture(TEXTURE,UV,-0.55);
	COLOR = vec4(mix(nitido.rgb,vec3(0.88,1.,1.),reflexo*vidro*0.85),nitido.a);
}
