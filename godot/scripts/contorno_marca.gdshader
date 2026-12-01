// Primeira passada do contorno (Contorno.aplicar): a malha do tamanho certo, sem cor nenhuma, so marca
// no stencil onde o corpo aparece. A casca inchada (contorno.gdshader) nao desenha ali: sobra so a borda
// em volta da silhueta, como no cliente, que desenha o corpo por cima da casca.
shader_type spatial;
render_mode blend_add, unshaded, fog_disabled, depth_draw_never, cull_back, shadows_disabled;
stencil_mode write, compare_always, 77;

void fragment() {
	ALBEDO = vec3(0.0);
}
