extends SceneTree
# Foto dos icones novos do Meshy (13/11/2026, ferramentas/icones/meshy_skills.py): HUD dream com a lista de skills
# aberta (Summoner 214-219, Rage Fighter 260-270, Force Wave 66), barra de atalhos e a fila de buffs com o GS e os
# buffs que nao tinham icone. Confere tambem que todo avulso carrega. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1600x900 --script res://testes/foto_icones.gd -- <pasta>

const SKILLS := [66, 214, 215, 217, 218, 219, 260, 261, 262, 263, 264, 265, 266, 267, 268, 269, 270]
const BUFFS := [98, 105, 106, 157, 158, 161, 162, 163, 164, 165, 166, 167, 169]


func _initialize() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	var falhas := 0
	for n in SKILLS:
		if HudMu.icone_avulso("skill", n) == null:
			print("  FALHA skill sem icone ", n); falhas += 1
	for n in BUFFS:
		if HudMu.icone_avulso("buff", n) == null:
			print("  FALHA buff sem icone ", n); falhas += 1
	root.size = Vector2i(1600, 900)
	var fundo := ColorRect.new()
	fundo.color = Color(0.16, 0.2, 0.17)
	fundo.size = Vector2(1600, 900)
	root.add_child(fundo)
	var h := HudMu.new()
	root.add_child(h)
	h.vida = 41209; h.vida_max = 42024; h.mana = 6010; h.mana_max = 30825
	h.sd = 2432; h.sd_max = 3000; h.ag = 166; h.ag_max = 400
	h.exp_atual = 30; h.exp_antes = 0; h.exp_prox = 100
	h.skills = SKILLS.duplicate()
	h.atalhos = [214, 215, 218, 219, 217, 260, 264, 265, 270, 66]
	h.skill_atual = 214
	h.lista_aberta = true
	h._ajustar()
	var j := JanelaBuffs.new()
	root.add_child(j)
	j.gear_score = 1234
	for b in BUFFS:
		j.por(b)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(pasta + "/jogo-icones.png")
	var pe := img.get_region(Rect2i(250, 900 - 330, 1100, 330))
	pe.resize(2200, 660, Image.INTERPOLATE_LANCZOS)
	pe.save_png(pasta + "/jogo-icones-zoom.png")
	print("foto ok, falhas: %d" % falhas)
	quit()
