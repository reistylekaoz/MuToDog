// Pecas de efeito da Sephora feitas no Meshy (ferramentas/sephora/efeitos, 08/11/2026): a pedra veio cinza, entao
// ela escurece e so o que e laranja/vermelho (a lava das fendas) acende. Uma textura so (sem PBR), pra luta ficar leve.
shader_type spatial;
render_mode cull_back;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float brilho = 3.0;

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float lava = clamp((c.r - c.b) * 3.0, 0.0, 1.0);
	ALBEDO = c * mix(0.35, 1.0, lava);
	EMISSION = c * lava * brilho;
	ROUGHNESS = 0.45;
	SPECULAR = 0.6;
}
