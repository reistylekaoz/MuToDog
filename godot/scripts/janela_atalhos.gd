class_name JanelaAtalhos
extends JanelaMU
# Menu do F10 (03/11, no jeito do "Main Menu" da MuDream): grade de icones, 5 por linha, a tecla no canto
# "(I)" e o nome embaixo. Clicar faz o mesmo que apertar a tecla (o sinal atalho leva o keycode pro jogo.gd), e o
# mouse em cima explica pra que serve. Abre no F10; Esc, o X ou Fechar fecham. Fecha sozinho depois do clique.
# Icones do Meshy desde 08/11: ferramentas/icones/menu_meshy.py grava icones/menu/<icone>.png (o desenho antigo
# era ferramentas/icones/menu.mjs).

signal atalho(tecla: int)
signal abrir_reset   # item sem tecla (Reset System, 12/11): abre a janela de reset e grand reset
signal abrir_colecoes   # item sem tecla (Colecoes, 12/11, rodada 27)
signal abrir_alma   # item sem tecla (Alma, 12/11, rodada 28)

# [tecla, rotulo da tecla, nome, pra que serve, icone]
const ITENS_TODOS := [
	[KEY_I, "I", "Inventario", "Itens, equipamento e zen. Arraste pra vestir.", "inventario"],
	[KEY_C, "C", "Personagem", "Pontos de forca, agilidade, vida e energia.", "personagem"],
	[KEY_T, "T", "Minhas quests", "As missoes que voce pegou e o que falta.", "quests"],
	[KEY_A, "A", "Arvore de master", "Pontos de master depois do nivel 400.", "master"],
	[-1, "", "Reset", "Reset e grand reset: o que falta e o premio.", "reset"],
	[-2, "", "Colecoes", "Entregue sets de armadura e ganhe bonus pra sempre.", "colecoes"],
	[-3, "", "Alma", "Pontos de alma de cada reset em 16 bonus.", "alma"],
	[KEY_M, "M", "Mover de mapa", "Viajar pra outro mapa pagando zen.", "mover"],
	[KEY_TAB, "Tab", "Minimapa", "O mapa do lugar onde voce esta.", "minimapa"],
	[KEY_ENTER, "Enter", "Chat", "Escrever pra quem esta perto.", "chat"],
	[KEY_J, "J", "Comandos do chat", "Os comandos de barra (/) que o chat aceita.", "comandos_chat"],
	[KEY_D, "D", "Comandos", "Troca, grupo, duelo e guilda com outro jogador.", "comandos"],
	[KEY_F, "F", "Amigos", "Lista de amigos e cartas.", "amigos"],
	[KEY_G, "G", "Guilda", "A sua guilda e os membros.", "guilda"],
	[KEY_H, "H", "Eventos", "Horario dos eventos e quanto falta pra abrir.", "eventos"],
	[KEY_K, "K", "Log de caca", "Dano, zen e exp por minuto e o dano no Boneco de Treino.", "log_caca"],
	[KEY_B, "B", "Gens", "Duprian ou Vanert: a guerra das familias.", "gens"],
	[KEY_X, "X", "Loja de cash", "Itens da loja do jogo.", "cash"],
	[KEY_Z, "Z", "MU Helper", "Configurar o que o helper caca e pega.", "helper"],
	[KEY_HOME, "Home", "Ligar o Helper", "Liga e desliga a caca automatica.", "ligar_helper"],
	[KEY_U, "U", "Menu do jogo", "Opcoes, trocar personagem e sair.", "menu_jogo"],
	[KEY_F1, "F1", "Ajuda", "Todos os atalhos de mouse e teclado.", "ajuda"],
]
# master desligada (JanelaMaster.LIGADA, 14/11): o item A sai da grade
static var ITENS: Array = ITENS_TODOS.filter(func(it): return JanelaMaster.LIGADA or it[4] != "master")
const COLUNAS := 6   # 16/11: 6 por linha com o Log de caca (21 itens em 4 linhas, 5 nao cabia em 480)
# 10/11 (print do Murilo: "dificil de ver os icones e os textos"): casa maior com fundo escuro (o icone
# nao some no azul), nome na letra do jogo em ate 2 linhas, sem corte, e a tecla num selo azul no canto.
const LADO := 72.0            # largura da casa
const ALTO := 72.0            # icone em cima, nome embaixo
const VAO := 6.0
const ICONE := 40.0
const NOME := 8               # tamanho do nome
const FUNDO_CASA := Color8(9, 15, 27)
const MARGEM := 10.0
const TOPO := 18.0            # linha de ajuda antes da grade
const PE := 50.0              # explicacao + Fechar (16/11: 50, a grade de 4 linhas cabe em 480)

var _sob := -1
var _icones := {}


func _init() -> void:
	var linhas := ceili(ITENS.size() / float(COLUNAS))
	super("Atalhos (F10)", MARGEM * 2 + COLUNAS * LADO + (COLUNAS - 1) * VAO, TITULO + TOPO + linhas * (ALTO + VAO) + PE)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for it in ITENS:
		var c: String = "res://icones/menu/%s.png" % it[4]
		if ResourceLoader.exists(c):
			_icones[it[4]] = load(c)


func abrir() -> void:
	centrar()
	visible = true
	trazer()
	print("TESTE atalhos aberto em %d,%d esc %.2f" % [pos.x, pos.y, _esc])


func alternar() -> void:
	if visible:
		fechar()
	else:
		abrir()


func rect_item(i: int) -> Rect2:
	return Rect2(MARGEM + (i % COLUNAS) * (LADO + VAO), TITULO + TOPO + (i / COLUNAS) * (ALTO + VAO), LADO, ALTO)


func _conteudo() -> void:
	var ouro: Color = TemaJoia.OURO if TemaJoia.ligado() else Color8(255, 204, 26)
	texto(Vector2(MARGEM, TITULO + 2), "Clique pra abrir. A tecla no canto faz o mesmo.", ouro)
	_sob = -1
	var f := get_theme_default_font()
	for i in ITENS.size():
		var r := rect_item(i)
		var em_cima := r.has_point(_mouse)
		if em_cima:
			_sob = i
		_botoes["i%d" % i] = [r, true]
		var d := 1.0 if em_cima and _apertado == "i%d" % i else 0.0
		# casa escura com aro azul; o mouse acende o aro e clareia o fundo
		var casa := TemaJoia.caixa(FUNDO_CASA.lightened(0.12) if em_cima else FUNDO_CASA,
			TemaJoia.OURO3 if em_cima else TemaJoia.OURO2, 4.0, 2 if em_cima else 1)
		if em_cima:
			casa.shadow_color = Color(TemaJoia.OURO, 0.4)
			casa.shadow_size = 4
		draw_style_box(casa, r)
		var tex: Texture2D = _icones.get(ITENS[i][4])
		if ITENS[i][4] == "reset":
			var cr := Vector2(r.position.x + LADO / 2 + d, r.position.y + 8 + ICONE / 2 + d)
			draw_circle(cr, ICONE * 0.56, Color(TemaJoia.OURO, 0.16 if em_cima else 0.11))
			draw_texture_rect(load("res://icones/hud/reset.png"), Rect2(cr - Vector2(ICONE, ICONE) / 2, Vector2(ICONE, ICONE)), false)
		if ITENS[i][4] == "colecoes":
			# a armadura Dragon Knight do proprio atlas de itens
			var ra := Rect2(r.position.x + (LADO - ICONE) / 2 + d, r.position.y + 8 + d, ICONE, ICONE)
			draw_circle(ra.get_center(), ICONE * 0.56, Color(TemaJoia.OURO, 0.16 if em_cima else 0.11))
			ItensMU.desenhar(self, {"grupo": 8, "numero": 29, "nivel": 0}, ra.grow(-3))
		if tex:
			var ri := Rect2(r.position.x + (LADO - ICONE) / 2 + d, r.position.y + 8 + d, ICONE, ICONE)
			# halo claro atras do icone: os escuros (Amigos, MU Helper) nao somem no fundo
			draw_circle(ri.get_center(), ICONE * 0.56, Color(TemaJoia.OURO, 0.16 if em_cima else 0.11))
			draw_circle(ri.get_center(), ICONE * 0.4, Color(TemaJoia.OURO, 0.08))
			draw_texture_rect(tex, ri, false)
		# selo da tecla no canto de cima
		var tecla: String = ITENS[i][1]
		if tecla != "":   # o Reset nao tem tecla (como na MuDream)
			var tw := f.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 6
			var rs := Rect2(r.end.x - tw - 2, r.position.y + 2, tw, 10)
			draw_style_box(TemaJoia.caixa(Color8(26, 79, 147), TemaJoia.OURO3 if em_cima else TemaJoia.OURO, 2.0), rs)
			draw_string(f, Vector2(rs.position.x, rs.end.y - 2.5), tecla, HORIZONTAL_ALIGNMENT_CENTER, tw, 7, Color.WHITE)
		# nome em ate 2 linhas, centrado embaixo do icone
		var linhas := _quebrar(ITENS[i][2], LADO - 6, NOME, f)
		var y0 := r.end.y - 4 - (linhas.size() - 1) * 9 + d
		for k in linhas.size():
			var bn := Vector2(r.position.x + 1, y0 + k * 9)
			draw_string_outline(f, bn, linhas[k], HORIZONTAL_ALIGNMENT_CENTER, LADO - 2, NOME, 3, Color(0, 0, 0, 0.9))
			draw_string(f, bn, linhas[k], HORIZONTAL_ALIGNMENT_CENTER, LADO - 2, NOME, Color.WHITE if em_cima else TemaJoia.TITULO)
	var y := A - 46
	if TemaJoia.ligado():
		TemaJoia.friso(self, Vector2(8, y - 4), Vector2(L - 8, y - 4), 0.6)
	else:
		draw_rect(Rect2(8, y - 4, L - 16, 1), COR[2])
	var dica: String = ("%s (%s): %s" % [ITENS[_sob][2], ITENS[_sob][1], ITENS[_sob][3]] if ITENS[_sob][1] != "" else
		"%s: %s" % [ITENS[_sob][2], ITENS[_sob][3]]) if _sob >= 0 else \
		"Passe o mouse num icone pra ver pra que serve."
	texto(Vector2(MARGEM, y), dica, TEXTO if _sob >= 0 else TemaJoia.APAGADO.lightened(0.3), false, L - 20)
	botao("fechar", Rect2((L - 60) / 2, A - 24, 60, 17), "Fechar")


# nome em linhas que cabem na casa (2 no maximo; a segunda corta com ".." se ainda sobrar)
func _quebrar(t: String, w: float, tam: int, f: Font) -> Array:
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= w:
		return [t]
	var p := t.split(" ")
	var a := p[0]
	var k := 1
	while k < p.size() and f.get_string_size(a + " " + p[k], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= w:
		a += " " + p[k]
		k += 1
	var resto := " ".join(p.slice(k))
	if resto == "":
		return [_cortar_tam(a, w, tam, f)]
	return [_cortar_tam(a, w, tam, f), _cortar_tam(resto, w, tam, f)]


# nome que nao cabe na casa termina em "..", como na MuDream
func _cortar_tam(t: String, w: float, tam: int, f: Font = null) -> String:
	if f == null:
		f = get_theme_default_font()
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= w:
		return t
	while t.length() > 1 and f.get_string_size(t + "..", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > w:
		t = t.substr(0, t.length() - 1)
	return t.strip_edges() + ".."


func _apertou(nome: String) -> void:
	if nome == "fechar":
		fechar()
	elif nome.begins_with("i"):
		var t: int = ITENS[int(nome.substr(1))][0]
		fechar()
		if t == -2:
			abrir_colecoes.emit()
			return
		if t == -3:
			abrir_alma.emit()
			return
		if t < 0:
			abrir_reset.emit()
			return
		atalho.emit(t)
