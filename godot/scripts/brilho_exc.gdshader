// Brilho do item excelente, como o cliente (RenderPartObjectEffect, ExcellentFlags): a propria
// textura da peca somada por cima (RENDER_TEXTURE | RENDER_BRIGHT), na luz que vai do roxo ao
// azul: Luminosity = sin(WorldTime * 0,002) * 0,5 + 0,5, cor (L, L * 0,3, 1 - L). Vai numa copia
// da malha (cada superficie com a sua textura), por cima da original.
shader_type spatial;
render_mode blend_add, fog_disabled, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear;

void fragment() {
	float l = sin(TIME * 2.0) * 0.5 + 0.5;
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * c.a * vec3(l, l * 0.3, 1.0 - l);
}
