extends SceneTree
# Aura por forca no jogo (14/11, estilo A aprovado): degrau por GS igual ao do servidor (AuraForca.cs), o C1 FB 70
# lido pelo ClienteMU, e o Boneco acendendo, trocando e apagando a aura; monstro e NPC nunca acendem; LOD leve.
# Ao vivo: testes/aura_vivo.sh. Uso: Godot --headless --path . -s testes/aura_jogo.gd   (falhas: 0)

var falhas := 0


func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func particulas(a: Aura) -> int:
	var n := 0
	for c in a.get_children():
		if c is CPUParticles3D:
			n += c.amount
	return n


func _initialize() -> void:
	# degrau por GS nas bordas
	var casos := {0: 0, 499: 0, 500: 1, 999: 1, 1000: 2, 1499: 2, 1500: 3, 1999: 3, 2000: 4, 2799: 4, 2800: 5,
		3799: 5, 3800: 6, 4599: 6, 4600: 7, 9000: 7}
	for gs in casos:
		ok(Aura.degrau_de_gs(gs) == casos[gs], "GS %d = degrau %d (deu %d)" % [gs, casos[gs], Aura.degrau_de_gs(gs)])
	# a mesma tabela do servidor
	var cs := FileAccess.get_file_as_string("res://../openmu/src/GameLogic/AuraForca.cs")
	var m := RegEx.create_from_string("Degraus = \\[([0-9, ]+)\\]").search(cs)
	ok(m != null and Array(m.get_string(1).split(", ")).map(func(x): return int(x)) == Aura.DEGRAUS,
		"Aura.DEGRAUS igual ao AuraForca.Degraus do servidor")

	# C1 FB 70 [id BE16, degrau, GS LE16]
	var cli = load("res://scripts/rede/cliente.gd").new()
	var visto := []
	cli.aura_forca.connect(func(q, d, g): visto.append([q, d, g]))
	cli._tratar(PackedByteArray([0xC1, 11, 0xFB, 0x70, 0x02, 0x00, 7, 0x2C, 0x12, 0, 0]))   # 0x0200 (eu), 4652
	cli._tratar(PackedByteArray([0xC1, 11, 0xFB, 0x70, 0x80, 0x15, 2, 0xE8, 0x03, 0, 0]))   # 0x8015 -> 21, 1000
	ok(visto.size() == 2 and visto[0] == [0x200, 7, 4652] and visto[1] == [21, 2, 1000], "C1 FB 70 lido: %s" % [visto])
	cli.free()

	# boneco de jogador: acende, troca de degrau, fica leve, apaga
	var b := Boneco.da_classe(0)
	root.add_child(b)
	ok(b != null and b.familia == "jogador", "DW e jogador")
	ok(Aura.pronta(), "texturas da aura no projeto")
	b.por_aura_forca(7)
	ok(b.aura_forca != null and b.aura_forca.degrau == 7 and b.aura_forca.estilo == "A", "degrau 7 acende o estilo A")
	var cheia := particulas(b.aura_forca)
	ok(b.aura_forca.get_child_count() >= 5, "degrau 7 tem brilho, chamas, brasas, nucleo e anel (%d nos)" % b.aura_forca.get_child_count())
	var a7 := b.aura_forca
	b.por_aura_forca(7)
	ok(b.aura_forca == a7, "mesmo degrau nao refaz")
	b.por_aura_forca(3)
	ok(b.aura_forca == a7 and b.aura_forca.degrau == 3, "troca pro degrau 3 na hora")
	b.por_aura_forca(7, true)
	ok(b.aura_forca.leve and particulas(b.aura_forca) * 2 < cheia, "LOD leve: %d particulas (cheia %d)" % [particulas(b.aura_forca), cheia])
	b.por_aura_forca(0)
	ok(b.aura_forca == null, "degrau 0 apaga")
	ok(not is_instance_valid(a7) or a7.is_queued_for_deletion(), "o no da aura sai")
	b.por_aura_forca(1)
	ok(b.aura_forca != null and b.aura_forca.degrau == 1, "degrau 1 acende de novo")
	b.queue_free()

	# monstro e NPC nunca acendem
	var mo := Boneco.novo("monster01")
	root.add_child(mo)
	mo.por_aura_forca(7)
	ok(mo.familia == "monstro" and mo.aura_forca == null, "monstro sem aura")
	mo.queue_free()
	var npc := Boneco.novo("marlon")
	if npc:
		root.add_child(npc)
		npc.por_aura_forca(7)
		ok(npc.aura_forca == null, "NPC sem aura (%s %s %s)" % [npc.familia, npc.nome_modelo, npc.degrau_forca])
		npc.queue_free()

	# entidade: anel de transformacao troca o boneco; de volta pro da classe a aura volta
	var e := Entidade.new()
	root.add_child(e)
	var b2 := Boneco.da_classe(16)
	e.boneco = b2
	e.add_child(b2)
	e.aura_forca = 5
	b2.por_aura_forca(5)
	var mo2 := Boneco.novo("monster01")
	e.trocar_boneco(mo2)
	ok(mo2.aura_forca == null, "transformado em monstro: sem aura")
	var b3 := Boneco.da_classe(16)
	e.trocar_boneco(b3)
	ok(b3.aura_forca != null and b3.aura_forca.degrau == 5, "voltou pra classe: aura 5 de novo")
	e.queue_free()

	# Option: a chave nova da janela
	var menu_src := FileAccess.get_file_as_string("res://scripts/menu_sistema.gd")
	ok(menu_src.contains("Other players' auras") and menu_src.contains("My aura"), "Option tem as 2 caixas da aura")
	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
