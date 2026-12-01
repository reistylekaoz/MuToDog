// Marca do golpe do boss no chao (07/11/2026): disco ou anel (dentro > 0) com borda forte, ondas correndo pra
// fora e o miolo enchendo da borda de dentro ate a de fora conforme o golpe chega (progresso 0..1).
// UV vem de -1 a 1 (a malha da GolpeBoss segue o relevo).
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.2, 0.05, 1.0);
uniform float dentro = 0.0;
uniform float progresso = 0.0;
uniform float tempo = 0.0;

void fragment() {
	float d = length(UV);
	if (d > 1.0 || d < dentro) {
		discard;
	}
	float borda = smoothstep(0.05, 0.0, 1.0 - d);
	if (dentro > 0.0) {
		borda = max(borda, smoothstep(0.05, 0.0, d - dentro));
	}
	float frente = mix(dentro, 1.0, progresso);
	float cheio = step(d, frente) * (0.25 + 0.2 * progresso);
	float ondas = 0.12 * (0.5 + 0.5 * sin(d * 30.0 - tempo * 8.0));
	// pisca mais rapido no fim
	float pisca = 0.85 + 0.15 * sin(tempo * mix(6.0, 30.0, progresso));
	ALBEDO = cor.rgb * (1.0 + borda);
	ALPHA = clamp((borda * 0.9 + cheio + ondas + 0.1) * pisca * cor.a, 0.0, 0.95);
}
