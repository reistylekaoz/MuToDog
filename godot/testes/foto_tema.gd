extends SceneTree
# Fotos da proposta de tema das janelas (14/11): as mesmas telas no azul padrao (0) e nos temas 1, 2 e 3
# (ferramentas/hud/tema_hud.mjs), no proprio jogo, em cima de uma print. Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1600x900 --script res://testes/foto_tema.gd -- <pasta> <0|1|2|3> [fundo.png]
# Sai <pasta>/t<N>-inventario.png, -personagem, -senha, -colecoes, -mostruario.

var pasta := "/tmp"
var n := 0
var raiz: Control
var vazio: Image


# mostruario: botao nos 4 estados, campo vazio/foco/com texto, abas, rolagem, marcar e as fontes
class Mostruario extends JanelaMU:
	var campos: Array = []

	func _init() -> void:
		super("Mostruario do tema", 300.0, 236.0)
		for i in 3:
			var e := LineEdit.new()
			e.max_length = 20
			e.add_theme_font_size_override("font_size", 10)
			e.position = Vector2(14, 74 + i * 20)
			e.size = Vector2(130, 16)
			e.placeholder_text = "Nome do personagem"
			JanelaMU.campo_preto(e)
			if i == 2:
				e.text = "Zoak de Lorencia"
			add_child(e)
			campos.append(e)

	func _conteudo() -> void:
		var f := get_theme_default_font()
		texto(Vector2(14, 25), "Botao: normal, mouse, apertado, desligado", TemaJoia.APAGADO, false, -1, HORIZONTAL_ALIGNMENT_LEFT, 8)
		var nomes := ["Aceitar", "Aceitar", "Aceitar", "Aceitar"]
		for e in 4:
			var r := Rect2(14 + e * 70, 36, 64, 20)
			TemaJoia.botao(self, r, e, "", minf(r.size.y / 2.0, 7.0))
			texto(Vector2(r.position.x, r.position.y + 4 + (0.5 if e == 2 else 0.0)), nomes[e], TemaJoia.cores(e)[2], false, r.size.x,
				HORIZONTAL_ALIGNMENT_CENTER)
		texto(Vector2(14, 62), "Campo: vazio, com foco, com texto", TemaJoia.APAGADO, false, -1, HORIZONTAL_ALIGNMENT_LEFT, 8)
		# abas (pecas quest_aba / quest_aba_fundo) e barra de rolar
		texto(Vector2(160, 62), "Abas e rolagem", TemaJoia.APAGADO, false, -1, HORIZONTAL_ALIGNMENT_LEFT, 8)
		draw_texture_rect(HudMu.peca("res://dados/hud/quest_aba_fundo.png"), Rect2(160, 74, 110, 16), false)
		draw_texture_rect(HudMu.peca("res://dados/hud/quest_aba.png"), Rect2(160, 74, 37, 16), false)
		for i in 3:
			texto(Vector2(160 + i * 36.7, 77), ["Itens", "Sets", "Bonus"][i], TemaJoia.TEXTO if i == 0 else TemaJoia.APAGADO, false, 36.7,
				HORIZONTAL_ALIGNMENT_CENTER, 8)
		draw_rect(Rect2(160, 90, 110, 42), Color(TemaJoia.FUNDO_CAMPO, 0.6))
		for i in 3:
			texto(Vector2(164, 93 + i * 13), ["Bronze Set", "Pad Set", "Sphinx Set"][i], TemaJoia.TEXTO, false, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
		rolagem(Rect2(270, 90, 10, 42), 12, 3, 4)
		caixa_marcar(Vector2(14, 140), true)
		texto(Vector2(27, 139), "Mostrar dano", TemaJoia.TEXTO, false, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
		caixa_marcar(Vector2(100, 140), false)
		texto(Vector2(113, 139), "Som", TemaJoia.TEXTO, false, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
		# fontes: titulo e corpo em 3 tamanhos
		TemaJoia.friso(self, Vector2(14, 156), Vector2(L - 14, 156), 0.8)
		var ft := HudMu.fonte_forte()
		draw_string(ft, Vector2(14, 176), "Lorencia 1234567890", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TemaJoia.TITULO)
		draw_string(f, Vector2(14, 192), "Corpo 10: Excellent Damage +2%  Defesa 1.540", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, TemaJoia.TEXTO)
		draw_string(f, Vector2(14, 206), "Corpo 8: Recupera 4% de vida ao matar monstros", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TemaJoia.TEXTO)
		draw_string(f, Vector2(14, 219), "Corpo 7: Zen 12.450.000  Nivel 400  Reset 12", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, TemaJoia.APAGADO)


func item(g: int, num: int, extra := {}) -> Dictionary:
	var d := {"grupo": g, "numero": num, "nivel": 0, "exc": 0, "anc": 0, "opcao": 0, "durabilidade": 130}
	d.merge(extra, true)
	return d


func foto(nome: String, c: Control) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	# recorte pelo que mudou em relacao ao fundo sozinho (as janelas se escalam cada uma do seu jeito)
	var r := Rect2()
	var w := img.get_width()
	var h := img.get_height()
	var x0 := w; var y0 := h; var x1 := 0; var y1 := 0
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			var p := img.get_pixel(x, y)
			var q := vazio.get_pixel(x, y)
			if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.06:
				x0 = mini(x0, x); y0 = mini(y0, y); x1 = maxi(x1, x); y1 = maxi(y1, y)
	r = Rect2(x0, y0, x1 - x0 + 2, y1 - y0 + 2)
	r = r.grow(12).intersection(Rect2(Vector2.ZERO, Vector2(img.get_size())))
	img.get_region(Rect2i(r)).save_png("%s/t%d-%s.png" % [pasta, n, nome])
	print("foto ", nome)


func limpar() -> void:
	for c in raiz.get_children():
		c.queue_free()
	await process_frame


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0] if a.size() > 0 else "/tmp"
	n = int(a[1]) if a.size() > 1 else 3
	root.size = Vector2i(1600, 900)
	HudMu.estilo = "dream"
	HudMu.tema = n
	TemaJoia.paleta(true)
	if n > 0:
		TemaJoia.paleta_tema(n)
	JanelaMU.paleta(true)
	var t := Theme.new()
	t.default_font_size = 17
	JanelaMU.tema_mu(t)
	if n > 0:
		t.default_font = HudMu.fonte_tema(2)
	ItensMU._carregar()
	var fundo := TextureRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if a.size() > 2:
		fundo.texture = ImageTexture.create_from_image(Image.load_from_file(a[2]))
	root.add_child(fundo)
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = t
	root.add_child(raiz)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	vazio = root.get_texture().get_image()

	# inventario (V) com alguns itens
	var inv := Inventario.new()
	inv.itens = {0: item(0, 19, {"nivel": 13, "exc": 63}), 2: item(7, 21, {"nivel": 11}), 3: item(8, 21, {"nivel": 11}),
		12: item(14, 13), 13: item(14, 14), 14: item(14, 16), 20: item(14, 3), 21: item(14, 3), 28: item(12, 15)}
	raiz.add_child(inv)
	inv.visible = true
	await foto("inventario", inv)
	await limpar()

	# personagem (C)
	var c := JanelaPersonagem.new()
	c.eu = {"nome": "Zoak", "classe": 16, "nivel": 400, "pontos": 25, "forca": 1200, "agilidade": 850, "vitalidade": 600,
		"energia": 300, "comando": 0, "vida": 2400, "vida_max": 2400, "mana": 900, "mana_max": 900}
	c.equip = {}
	raiz.add_child(c)
	c.visible = true
	c._ajustar()
	await foto("personagem", c)
	await limpar()

	# caixa com campo de texto (senha da conta), com foco e texto
	var cx := CaixaMU.new(["Digite a senha da conta pra abrir o bau"], true, true)
	raiz.add_child(cx)
	await process_frame
	cx._campo.secret = false
	cx._campo.text = "minhasenha"
	cx._campo.grab_focus()
	await foto("senha", cx)
	await limpar()

	# colecoes (abas, lista, botoes)
	var j := JanelaColecoes.new()
	raiz.add_child(j)
	j.mochila = {12: item(7, 0, {"nivel": 3}), 20: item(7, 0)}
	j.zen_meu = 50000000
	j.definir({1: 0})
	j.abrir()
	await foto("colecoes", j)
	await limpar()

	# 14/11 (tema 3 padrao): Alma, Reset, loja de cash, uma tela de evento (Templo), Option e login
	var al := JanelaAlma.new()
	raiz.add_child(al)
	var pa := []
	pa.resize(16)
	pa.fill(0)
	pa[0] = 40; pa[4] = 10; pa[6] = 70
	al.definir(50, 50, pa)
	al.abrir()
	await foto("alma", al)
	await limpar()
	var rs := JanelaReset.new()
	raiz.add_child(rs)
	rs.definir({"ligado": true, "resets": 10, "limite": 50, "nivel": 400, "zen": 51000000, "pontos": 31500, "grand": 2,
		"grand_limite": 5, "grand_resets": 50, "grand_zen": 300000000, "grand_pontos": 9000})
	rs.abrir()
	await foto("reset", rs)
	await limpar()
	var lc := LojaCash.new()
	raiz.add_child(lc)
	lc.abrir("Zoak")
	await foto("cash", lc)
	await limpar()
	var tp := JanelaTemplo.new()
	raiz.add_child(tp)
	tp.abrir(400, false)
	await foto("evento", tp)
	await limpar()
	var ms := MenuSistema.new()
	raiz.add_child(ms)
	await process_frame
	ms.alternar(2.0)
	ms.pagina = "opcao"
	ms._ajustar()
	await foto("option", ms)
	await limpar()
	var lg := LoginCena.new()
	lg.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(lg)
	await process_frame
	lg.set_process(false)
	await foto("login", lg)
	await limpar()

	# mostruario das pecas e das fontes
	var m := Mostruario.new()
	raiz.add_child(m)
	m.centrar()
	await process_frame
	m.campos[1].grab_focus()
	await foto("mostruario", m)
	quit()
