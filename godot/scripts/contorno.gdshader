// Contorno do mouse em cima (RenderPartObjectEdge com RENDER_BRIGHT do cliente): a malha desenhada de
// novo inchada pela normal, misturada (o cliente soma; no chao claro do VisualDream o somado vira rosa) e so as faces de tras (cull_front). O corpo na frente tampa o miolo
// e sobra a borda em volta da silhueta. Vai como material_overlay (Contorno.aplicar), duas passadas:
// a larga fraca e a fina forte, como as duas do cliente (BoneScale 1,2 e 1,08).
// Sem escrever POSITION: no navegador ele fica indefinido onde nao e escrito.
shader_type spatial;
render_mode blend_mix, unshaded, fog_disabled, depth_draw_never, cull_front, shadows_disabled;
stencil_mode read, compare_not_equal, 77;

uniform vec4 cor : source_color = vec4(0.16, 0.7, 0.0, 1.0);
uniform float espessura = 0.05;   // metros (Contorno.par ja poe o minimo em pixels da camera)

void vertex() {
	float s = max(length(MODEL_MATRIX[0].xyz), 0.00001);
	VERTEX += normalize(NORMAL) * espessura / s;
}

void fragment() {
	ALBEDO = cor.rgb;
	ALPHA = cor.a;
}
