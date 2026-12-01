class_name JanelaQuestsMain
extends JanelaMU
# Main quests (11/11/2026, pedido do Murilo, no jeito do "Quest System" da MuDream). Duas caras:
# - lista (tecla T): as missoes ativas por mapa na esquerda; na direita a historia, o objetivo, o progresso
#   (monstro x/total) e o premio (experiencia, zen e pontos), com Abandonar e Fechar;
# - Zoak (falou com o NPC 905): a missao da vez daquele mapa, com Aceitar ou Entregar (ou o aviso de que acabou).
# As quests vem de dados/quests_main.json (ferramentas/quests_main.py); o estado vem do servidor (C2 FB 30,
# GameLogic/QuestsMain.cs): por cadeia, a ativa (0 = nenhuma), quantas ja entregou e as mortes da ativa.

signal pedir(acao: int, cadeia: int)     # 0x31 aceitar, 0x32 entregar, 0x33 abandonar

const COR_MAIN := Color8(240, 190, 90)
const COR_NOME := Color8(120, 225, 150)
const COR_AVISO := Color8(235, 90, 80)
const ESQ := 172.0
const LINHA := 13.0

var cadeias := {}        # id -> {id, nome, mapas, quests}
var estado := {}         # id -> {ativa, feitas, mortes}
var modo := "lista"
var zoak := 0            # cadeia do Zoak aberto
var escolhida := 0       # cadeia escolhida na lista
var _primeira := 0
var _linhas := []        # [Rect2, cadeia] das linhas clicaveis da lista
var _confirma := false   # Abandonar pede um segundo clique


func _init() -> void:
	super("Missoes", 470, 300)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if FileAccess.file_exists("res://dados/quests_main.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://dados/quests_main.json"))
		if d is Array:
			for c in d:
				cadeias[int(c.id)] = c


func ativas() -> Array:
	var l := []
	for id in cadeias:
		var e: Dictionary = estado.get(id, {})
		if int(e.get("ativa", 0)) > 0 and int(e.ativa) <= cadeias[id].quests.size():
			l.append(id)
	return l


func definir(lista: Array) -> void:
	estado.clear()
	for e in lista:
		estado[int(e.cadeia)] = {"ativa": int(e.ativa), "feitas": int(e.feitas), "mortes": int(e.mortes)}
	var a := ativas()
	if escolhida not in a:
		escolhida = a[0] if not a.is_empty() else 0
	var t := []
	for id in a:
		t.append("%s %d %d/%d" % [cadeias[id].nome, estado[id].ativa, estado[id].mortes, quest(id, estado[id].ativa).quantidade])
	print("TESTE quests main %d ativas: %s" % [a.size(), t])
	queue_redraw()


func morte(id: int, ativa: int, mortes: int) -> void:
	var e: Dictionary = estado.get(id, {"ativa": ativa, "feitas": ativa - 1, "mortes": 0})
	e.ativa = ativa
	e.mortes = mortes
	estado[id] = e
	queue_redraw()


func quest(id: int, n: int) -> Dictionary:
	if not cadeias.has(id) or n < 1 or n > cadeias[id].quests.size():
		return {}
	return cadeias[id].quests[n - 1]


# o sinal em cima do Zoak do mapa (12/11, no jeito da MuDream): "quest_nova" (!) com missao pra pegar, "quest_andando"
# (V apagado) com a missao em andamento, "quest_pronta" (V aceso) pra entregar; "" sem missao no mapa ou tudo feito
func marca_mapa(mapa: int) -> String:
	for id in cadeias:
		if mapa in cadeias[id].get("mapas", []).map(func(x): return int(x)):
			var e: Dictionary = estado.get(id, {"ativa": 0, "feitas": 0, "mortes": 0})
			if int(e.ativa) > 0:
				var q := quest(id, int(e.ativa))
				return "quest_pronta" if not q.is_empty() and int(e.mortes) >= int(q.quantidade) else "quest_andando"
			return "quest_nova" if int(e.feitas) < cadeias[id].quests.size() else ""
	return ""


func abrir_lista() -> void:
	modo = "lista"
	titulo = "Missoes"
	if not visible:
		centrar()
	visible = true
	trazer()
	print("TESTE quests main lista")


func abrir_zoak(id: int) -> void:
	modo = "zoak"
	zoak = id
	titulo = "Zoak"
	if not visible:
		centrar()
	visible = true
	trazer()
	var e: Dictionary = estado.get(id, {})
	print("TESTE zoak %d %s ativa %d feitas %d" % [id, cadeias.get(id, {}).get("nome", "?"), int(e.get("ativa", 0)), int(e.get("feitas", 0))])


func alternar() -> void:
	if visible and modo == "lista":
		fechar()
	else:
		abrir_lista()


func _conteudo() -> void:
	_linhas.clear()
	if modo == "zoak":
		_conteudo_zoak()
	else:
		_conteudo_lista()


func _conteudo_lista() -> void:
	var a := ativas()
	var r := Rect2(8, TITULO + 6, ESQ, A - TITULO - 36)
	draw_rect(r, TemaJoia.FUNDO_CAMPO)
	draw_rect(r, TemaJoia.OURO2, false, 1.0)
	var y := r.position.y + 5
	var cabe := int((r.size.y - 10) / LINHA)
	var itens := []
	for id in a:
		itens.append([0, id])
		itens.append([1, id])
	_primeira = clampi(_primeira, 0, maxi(0, itens.size() - cabe))
	for i in range(_primeira, mini(itens.size(), _primeira + cabe)):
		var it: Array = itens[i]
		var id: int = it[1]
		if it[0] == 0:
			draw_rect(Rect2(r.position.x + 6, y + 2, 8, 8), TemaJoia.OURO2)
			draw_rect(Rect2(r.position.x + 8, y + 5.5, 4, 1), TemaJoia.TEXTO)
			texto(Vector2(r.position.x + 18, y), cadeias[id].nome, TemaJoia.TITULO, true, ESQ - 26)
		else:
			var q := quest(id, estado[id].ativa)
			var lr := Rect2(r.position.x + 12, y - 1, ESQ - 20, LINHA)
			if id == escolhida:
				draw_rect(lr, Color(TemaJoia.OURO, 0.18))
				draw_rect(lr, TemaJoia.OURO, false, 1.0)
			var pronto: bool = estado[id].mortes >= q.quantidade
			texto(Vector2(lr.position.x + 4, y), "[Main] " + q.nome, COR_NOME if pronto else COR_MAIN, false, lr.size.x - 6, HORIZONTAL_ALIGNMENT_LEFT, 9)
			_linhas.append([lr, id])
		y += LINHA
	if a.is_empty():
		texto(Vector2(r.position.x + 8, r.position.y + 8), "Nenhuma missao ativa.", TemaJoia.APAGADO, false, ESQ - 16)
		texto(Vector2(r.position.x + 8, r.position.y + 24), "Fale com o Zoak dos mapas", TemaJoia.APAGADO, false, ESQ - 16, HORIZONTAL_ALIGNMENT_LEFT, 9)
		texto(Vector2(r.position.x + 8, r.position.y + 36), "pra pegar a primeira.", TemaJoia.APAGADO, false, ESQ - 16, HORIZONTAL_ALIGNMENT_LEFT, 9)
	rolagem(Rect2(r.end.x - 8, r.position.y + 2, 8, r.size.y - 4), itens.size(), cabe, _primeira)
	var feitas := 0
	var total := 0
	for id in cadeias:
		total += cadeias[id].quests.size()
		feitas += int(estado.get(id, {}).get("feitas", 0))
	texto(Vector2(8, A - 26), "Ativas: %d   Feitas: %d de %d" % [a.size(), feitas, total], TemaJoia.APAGADO.lightened(0.3), false, ESQ, HORIZONTAL_ALIGNMENT_LEFT, 9)
	var d := Rect2(ESQ + 16, TITULO + 6, L - ESQ - 24, A - TITULO - 36)
	if escolhida > 0:
		_detalhe(d, escolhida, estado[escolhida].ativa, estado[escolhida].mortes, true)
	else:
		draw_rect(d, TemaJoia.FUNDO_CAMPO)
		draw_rect(d, TemaJoia.OURO2, false, 1.0)
		texto(Vector2(d.position.x, d.position.y + d.size.y / 2 - 6), "O Zoak espera voce em cada mapa com missoes.",
			TemaJoia.APAGADO, false, d.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	botao("abandonar", Rect2(ESQ + 16, A - 26, 100, 18), "Confirmar abandono" if _confirma else "Abandonar missao", escolhida > 0)
	botao("fechar", Rect2(L - 88, A - 26, 80, 18), "Fechar")


func _conteudo_zoak() -> void:
	var c: Dictionary = cadeias.get(zoak, {})
	var d := Rect2(8, TITULO + 22, L - 16, A - TITULO - 52)
	if c.is_empty():
		texto(Vector2(8, TITULO + 6), "Nao tenho missoes neste mapa.", TemaJoia.TEXTO, false, L - 16)
		botao("fechar", Rect2(L - 88, A - 26, 80, 18), "Fechar")
		return
	var e: Dictionary = estado.get(zoak, {"ativa": 0, "feitas": 0, "mortes": 0})
	var total: int = c.quests.size()
	texto(Vector2(10, TITULO + 5), "Missoes de %s: %d de %d feitas" % [c.nome, mini(e.feitas, total), total], TemaJoia.TITULO, true, L - 20)
	if e.ativa == 0 and e.feitas >= total:
		draw_rect(d, TemaJoia.FUNDO_CAMPO)
		draw_rect(d, TemaJoia.OURO2, false, 1.0)
		texto(Vector2(d.position.x, d.position.y + d.size.y / 2 - 18), "Voce completou todas as missoes de %s." % c.nome,
			COR_NOME, true, d.size.x, HORIZONTAL_ALIGNMENT_CENTER, 11)
		texto(Vector2(d.position.x, d.position.y + d.size.y / 2 + 2), "Nao ha mais missao principal neste mapa. Procure o Zoak de outro mapa.",
			TemaJoia.TEXTO, false, d.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		botao("fechar", Rect2(L - 88, A - 26, 80, 18), "Fechar")
		return
	if e.ativa > 0:
		_detalhe(d, zoak, e.ativa, e.mortes, true)
		var q := quest(zoak, e.ativa)
		var pronto: bool = e.mortes >= q.quantidade
		if pronto:
			botao("entregar", Rect2(8, A - 26, 120, 18), "Entregar missao")
		else:
			texto(Vector2(10, A - 24), "Faltam %d %s. Volte aqui quando terminar." % [q.quantidade - e.mortes, q.monstro],
				COR_MAIN, false, L - 110)
	else:
		_detalhe(d, zoak, e.feitas + 1, 0, false)
		botao("aceitar", Rect2(8, A - 26, 120, 18), "Aceitar missao")
	botao("fechar", Rect2(L - 88, A - 26, 80, 18), "Fechar")


# a ficha da missao: nome, historia, objetivo, progresso e premio
func _detalhe(r: Rect2, id: int, n: int, mortes: int, com_progresso: bool) -> void:
	var q := quest(id, n)
	if q.is_empty():
		return
	var f := get_theme_default_font()
	var topo := Rect2(r.position, Vector2(r.size.x, 24))
	draw_rect(topo, Color(TemaJoia.OURO, 0.10))
	draw_rect(topo, TemaJoia.OURO2, false, 1.0)
	texto(Vector2(r.position.x, r.position.y + 6), q.nome, COR_NOME, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 12)
	var c := Rect2(r.position.x, topo.end.y + 4, r.size.x, r.size.y - 28)
	draw_rect(c, TemaJoia.FUNDO_CAMPO)
	draw_rect(c, TemaJoia.OURO2, false, 1.0)
	var x := c.position.x + 8
	var w := c.size.x - 16
	var y := c.position.y + 6
	draw_multiline_string(f, Vector2(x, y + 8), str(q.historia), HORIZONTAL_ALIGNMENT_LEFT, w, 8, 6, TemaJoia.TEXTO)
	var linhas := f.get_multiline_string_size(str(q.historia), HORIZONTAL_ALIGNMENT_LEFT, w, 8).y
	y += minf(linhas, 66) + 4
	texto(Vector2(x, y), "Objetivo: derrote %d %s (em qualquer mapa)." % [q.quantidade, q.monstro], TemaJoia.TEXTO, true, w, HORIZONTAL_ALIGNMENT_LEFT, 9)
	y += 12
	texto(Vector2(x, y), "Vale sozinho ou em grupo (o grupo precisa estar no mesmo mapa).", COR_AVISO, false, w, HORIZONTAL_ALIGNMENT_LEFT, 8)
	y += 15
	_faixa(Rect2(x - 2, y, w + 4, 13), "Detalhe da missao")
	y += 16
	var barra := Rect2(x + 6, y, w - 12, 12)
	draw_rect(barra, Color(0, 0, 0, 0.5))
	if com_progresso:
		var fr := clampf(float(mortes) / maxf(1, q.quantidade), 0, 1)
		draw_rect(Rect2(barra.position, Vector2(barra.size.x * fr, barra.size.y)), Color(TemaJoia.OURO, 0.35))
	texto(Vector2(barra.position.x + 4, y + 1), q.monstro, COR_NOME, false, barra.size.x / 2, HORIZONTAL_ALIGNMENT_LEFT, 9)
	texto(Vector2(barra.position.x, y + 1), "%s / %s" % [_mil(mortes if com_progresso else 0), _mil(q.quantidade)], TemaJoia.TEXTO, false,
		barra.size.x - 4, HORIZONTAL_ALIGNMENT_RIGHT, 9)
	y += 18
	_faixa(Rect2(x - 2, y, w + 4, 13), "Recompensa")
	y += 16
	for p in [["Experiencia", _mil(q.exp)], ["Zen", _mil(q.zen)], ["Pontos de atributo", str(int(q.pontos))]]:
		draw_rect(Rect2(x + 6, y, w - 12, 12), Color(0, 0, 0, 0.35))
		texto(Vector2(x + 10, y + 1), "%s: %s" % p, COR_MAIN, false, w - 20, HORIZONTAL_ALIGNMENT_LEFT, 9)
		y += 14


func _faixa(r: Rect2, t: String) -> void:
	draw_rect(r, Color(TemaJoia.OURO, 0.16))
	draw_rect(Rect2(r.position.x + 4, r.position.y + 4, 5, 5), COR_MAIN)
	texto(Vector2(r.position.x + 14, r.position.y + 1), t, TemaJoia.TITULO, true, r.size.x - 16, HORIZONTAL_ALIGNMENT_LEFT, 9)


static func _mil(v) -> String:
	var s := str(int(v))
	var o := ""
	while s.length() > 3:
		o = "." + s.right(3) + o
		s = s.left(s.length() - 3)
	return s + o


func _clique(p: Vector2, _duplo: bool) -> void:
	for l in _linhas:
		if l[0].has_point(p):
			escolhida = l[1]
			_confirma = false
			queue_redraw()
			return


func _roda(_p: Vector2, passo: int) -> void:
	_primeira = maxi(0, _primeira + passo)
	queue_redraw()


func _apertou(nome: String) -> void:
	match nome:
		"fechar":
			_confirma = false
			fechar()
		"aceitar":
			pedir.emit(0x31, zoak)
		"entregar":
			pedir.emit(0x32, zoak)
		"abandonar":
			if escolhida > 0 and _confirma:
				pedir.emit(0x33, escolhida)
				_confirma = false
			else:
				_confirma = true
	queue_redraw()
