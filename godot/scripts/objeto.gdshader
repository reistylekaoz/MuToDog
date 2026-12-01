// Objeto do mapa no jeito do cliente (ZzzObject + ZzzBMD): sem sol do Godot e sem brilho
// especular. A luz e a do chao embaixo do objeto (RequestTerrainLight: mapa de luz + fogo)
// vezes a inclinacao da face com a luz fixa do MU (0, -1,5, 0) no espaco do modelo:
// max(0,4 - 1,2 * normal.y, 0,2), com a normal ja girada pelo objeto (Y do MU = -Z do Godot).
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D textura : filter_linear_mipmap, repeat_enable;
uniform sampler2D luz_mapa : filter_linear;
uniform sampler2D luz_extra : filter_linear, hint_default_black;
uniform float brilho = 1.0;
// visual dream (VisualDream): o preto da luz pintada sobe pro piso (sombra clara e azulada); 0 = o original
uniform vec3 piso = vec3(0.0);
vec3 levanta(vec3 l) {
	return piso + (vec3(1.0) - piso) * l;
}
// visual dream por mapa: tira parte da cor (cinza 0..1) e tinge (Deep Dungeon: pedra cinza como no MuDream)
uniform float cinza = 0.0;
uniform vec3 tinta = vec3(1.0);
vec3 tom(vec3 c) {
	return mix(c, vec3(dot(c, vec3(0.299, 0.587, 0.114))), cinza) * tinta;
}

uniform float corte = 0.0;
uniform vec2 rolagem = vec2(0.0);

void vertex() {
	// origem do objeto em tiles: Godot (x, z) = MU (x, -y) / 100
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 uv = (vec2(o.x, -o.z) + 0.5) / 256.0;
	vec3 luz = levanta(texture(luz_mapa, uv).rgb + texture(luz_extra, uv).rgb);
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	// visual dream: a face de costas pra luz do MU nao passa do piso (telhado e parede sem breu)
	float lum = max(0.4 + 1.2 * n.z, 0.2 + piso.g);
	COLOR = vec4(min(luz * lum, vec3(1.0)), 1.0);
}

void fragment() {
	vec4 t = texture(textura, UV + rolagem);
	if (corte > 0.0 && t.a < corte) {
		discard;
	}
	vec3 c = tom(t.rgb) * COLOR.rgb * brilho;
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
}
