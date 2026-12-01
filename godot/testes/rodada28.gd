extends SceneTree
# Rodada 28 (alma, 12/11): dados do alma.json, efeito por ponto e pelo maior marco (igual o Alma.Efeito do servidor),
# pacote C2 FB 50, janela (+1, +10, abas, Refazer com zen ou joias) e a alma na janela C.
# Ao vivo: testes/rodada28_vivo.sh. Uso: Godot --headless --path . -s testes/rodada28.gd   (falhas: 0)

var falhas := 0

func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1

func _initialize() -> void:
	var d := JanelaAlma.dados()
	var els: Array = d.get("elementos", [])
	ok(els.size() == 16, "16 elementos (%d)" % els.size())
	ok(int(d.pontos_por_reset) == 10 and int(d.maximo) == 100, "10 pontos por reset, 100 por elemento")
	ok(int(d.refazer.zen) == 100000000 and int(d.refazer.joias) == 10, "refazer: 100 mi de zen ou 10 joias")
	var ids := []
	for e in els:
		ids.append(int(e.id))
		ok(e.marcos.size() == 3 and int(e.marcos[0][0]) == 40 and int(e.marcos[2][0]) == 100 and d.tipos.has(e.tipo)
			and d.tipos.has(e.marcos[0][1]), "%s: 3 marcos (40, 70, 100) com tipo conhecido" % e.nome)
	ok(ids == range(16), "ids de 0 a 15 na ordem")
	for i in 16:
		ok(JanelaAlma.icone(i) != null, "icone do elemento %d" % i)
	ok(ResourceLoader.exists("res://icones/menu/alma.png"), "icone da Alma no F10")

	# efeito: ponto vezes o valor, e o maior marco alcancado (nao somam)
	var dano: Dictionary = els[0]
	ok(JanelaAlma.efeito(dano, 0) == [], "0 pontos nao da nada")
	ok(JanelaAlma.efeito(dano, 39) == [["dano", 12.0 * 39]], "39 pontos: so o por ponto")
	ok(JanelaAlma.efeito(dano, 40) == [["dano", 480.0], ["dano", 100.0]], "40 pontos: liga o marco de 40")
	ok(JanelaAlma.efeito(dano, 100) == [["dano", 1200.0], ["dano", 400.0]], "100 pontos: vale so o marco de 100")
	var p := []
	p.resize(16)
	p.fill(0)
	p[0] = 40
	p[4] = 10
	p[6] = 70
	var s := JanelaAlma.soma(p)
	ok(is_equal_approx(s.dano, 580.0) and is_equal_approx(s.def, 200.0) and is_equal_approx(s.hp_pct, 14.0) and is_equal_approx(s.hp, 2500.0),
		"soma por tipo %s" % s)
	ok(JanelaAlma.texto_bonus("exp", 0.025 * 3) == "Experiencia +0,075%", "texto com %% e virgula (%s)" % JanelaAlma.texto_bonus("exp", 0.075))
	ok(JanelaAlma.texto_bonus("dano", 1200) == "Dano min. e max. +1.200", "texto com milhar (%s)" % JanelaAlma.texto_bonus("dano", 1200))

	# pacote: total LE16, livres LE16, 16 x pontos
	var cli = load("res://scripts/rede/cliente.gd").new()
	var veio := []
	cli.alma.connect(func(t, l, pts): veio.append([t, l, pts]))
	var b := PackedByteArray([0xC2, 0, 25, 0xFB, 0x50, 0xC4, 0x09, 0x30, 0x02])
	var pts := PackedByteArray()
	pts.resize(16)
	pts[0] = 100
	pts[15] = 60
	b.append_array(pts)
	cli._tratar(b)
	ok(veio.size() == 1 and veio[0][0] == 2500 and veio[0][1] == 560 and veio[0][2][0] == 100 and veio[0][2][15] == 60,
		"C2 FB 50 vira total 2500, livres 560 e os pontos")
	cli.free()

	# janela: +1 e +10 mandam [elemento, qtd]; Refazer pede confirmacao e manda zen ou joias
	var j := JanelaAlma.new()
	var poe := []
	var refez := []
	j.por.connect(func(e, q): poe.append([e, q]))
	j.refazer.connect(func(x): refez.append(x))
	j.definir(50, 50, p)
	j._apertou("m6_10")
	j._apertou("m13_1")
	ok(poe == [[6, 10], [13, 1]], "+10 e +1 mandam elemento e qtd (%s)" % [poe])
	j._apertou("aba2")
	ok(j.aba == 2, "troca de aba")
	j._apertou("refazer")
	ok(j.confirmando and refez.is_empty(), "Refazer so abre a confirmacao")
	j._apertou("m0_1")
	ok(poe.size() == 2, "com a confirmacao aberta, o resto nao clica")
	j._apertou("sim_joia")
	ok(refez == [true] and not j.confirmando, "Pagar com joias manda joias")
	j._apertou("refazer")
	j._apertou("nao")
	ok(refez == [true] and not j.confirmando, "Cancelar nao manda nada")
	j.mochila = {12: {"grupo": 14, "numero": 13, "durabilidade": 7}, 13: {"grupo": 14, "numero": 13, "durabilidade": 5},
		0: {"grupo": 14, "numero": 13, "durabilidade": 9}, 14: {"grupo": 14, "numero": 14, "durabilidade": 9}}
	ok(j.joias() == 12, "conta as Jewel of Bless da mochila, pilhas somadas (%d)" % j.joias())
	j.free()

	# janela C: dano, defesa e status da alma
	var c := JanelaPersonagem.new()
	c.eu = {"classe": 1 << 1, "forca": 400, "agilidade": 150}
	var d0 := c.dano()
	var df0 := c.defesa()
	c.alma = {"dano": 480.0, "def": 200.0, "status": 20.0}
	ok(c.st("forca") == 420, "status da alma soma (%d)" % c.st("forca"))
	ok(c.dano().x >= d0.x + 480 and c.defesa() >= df0 + 200, "dano e defesa somam a alma (%s -> %s, %d -> %d)" % [d0, c.dano(), df0, c.defesa()])
	c.free()

	print("falhas: %d" % falhas)
	quit(1 if falhas else 0)
