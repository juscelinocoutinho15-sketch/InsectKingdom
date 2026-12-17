shader_type canvas_item;

// Reduz o retrato mantendo os traços finos das antenas e dos óculos.
void fragment() {
	vec4 soma = vec4(0.0);
	for (int i = 0; i < 5; i++) {
		for (int j = 0; j < 5; j++) {
			vec2 delta = (vec2(float(i),float(j))-2.0)*1.45;
			vec3 cor = texture(TEXTURE,UV+delta*TEXTURE_PIXEL_SIZE).rgb;
			float alfa = smoothstep(0.033,0.105,distance(cor,vec3(0.357,0.115,0.190)));
			soma += vec4(cor*alfa,alfa);
		}
	}
	COLOR = vec4(soma.rgb/max(soma.a,0.001),soma.a/25.0);
}
