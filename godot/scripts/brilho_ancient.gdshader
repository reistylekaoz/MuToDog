// Brilho do item ancient, como o cliente (RenderPartObjectEffect, AncientDiscriminator): o
// Chrome02 somado com RENDER_CHROME3 (u = normal . LightVector (0, -0,1, -0,8) do BMD, v = 1 - u,
// na normal do modelo, coordenadas do MU), na cor ancient do item (azure, ou gold em alguns),
// acendendo e apagando: Alpha = sin(WorldTime * 0,001) * 0,5 + 0,4. Vai como material_overlay
// (ou next_pass do brilho do nivel).
shader_type spatial;
render_mode blend_add, fog_disabled, unshaded, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D cromo2 : repeat_disable, filter_nearest;
uniform vec3 cor = vec3(0.1, 0.6, 1.0);

varying vec2 uv_cromo3;

void vertex() {
	float u = dot(NORMAL, vec3(0.0, -0.1, -0.8));
	uv_cromo3 = vec2(u, 1.0 - u);
}

void fragment() {
	float a = max(sin(TIME) * 0.5 + 0.4, 0.0);
	ALBEDO = texture(cromo2, uv_cromo3).rgb * cor * a;
}
