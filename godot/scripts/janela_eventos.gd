class_name JanelaEventos
extends JanelaMU
# Horario dos eventos (10/11, pedido do Murilo: "igual o do mu dream", o "Events Timer" da tecla H): um cartao por
# evento com a arte, o nome, a contagem ate abrir (ou ate fechar, se esta aberto), o proximo horario em Brasilia e
# a faixa de nivel com o cadeado (dourado = seu nivel entra, cinza = nao entra). 4 cartoes por pagina, setas embaixo.
# Os horarios vem do servidor (C2 FB 20, GameLogic/AgendaEventos.cs, o mesmo Timetable do site), em UTC.
# Arte: Meshy (ferramentas/hud/meshy/evento_*.png -> icones/eventos/*.png).

const POR_PAGINA := 4
const CARTAO := Vector2(204, 124)
const VAO := 8.0
const MARGEM := 10.0
const TOPO := 18.0
const PE := 34.0
const FUSO := -3 * 3600               # Brasilia

# tipo -> [nome, arte, o que e]
const EVENTOS := {
	0: ["Blood Castle", "bc", "Leve a arma ao Arcanjo."],
	1: ["Devil Square", "ds", "Ondas de monstros na arena."],
	2: ["Chaos Castle", "cc", "Todos contra todos."],
	3: ["Happy Hour", "hh", "Experiencia x1,5 no mundo."],
	4: ["Invasao Dourada", "dourado", "Dourados com caixas."],
	5: ["Dragao Vermelho", "dragao", "Dragoes atacam as cidades."],
	6: ["Mago Branco", "mago", "O Mago invade uma cidade."],
	7: ["Torre de Kanturu", "kanturu", "Maya e Nightmare na Torre."],
	8: ["Invasao dos Goblins", "goblins", "Goblins do bau no Deep Dungeon."],
}

var eventos: Array = []                # [{tipo, duracao, nivel_min, nivel_max, horas}]
var nivel_de: Callable = func(): return 1
var agora_de: Callable = func(): return int(Time.get_unix_time_from_system())
var pagina := 0
var _artes := {}
var _carregou := false
var _relogio := 0.0


func _init() -> void:
	super("Horario dos eventos (H)", MARGEM * 2 + CARTAO.x * 2 + VAO, TITULO + TOPO + CARTAO.y * 2 + VAO + PE)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for t in EVENTOS:
		var c: String = "res://icones/eventos/%s.png" % EVENTOS[t][1]
		if ResourceLoader.exists(c):
			_artes[t] = load(c)


func abrir() -> void:
	centrar()
	visible = true
	trazer()
	print("TESTE eventos aberto")


func alternar() -> void:
	if visible:
		fechar()
	else:
		abrir()


func definir(lista: Array) -> void:
	eventos = lista
	_carregou = true
	pagina = clampi(pagina, 0, _paginas() - 1)
	var l := []
	for e in eventos:
		var s := situacao(e)
		l.append("%s %s %d" % [EVENTOS.get(e.tipo, ["?"])[0], "aberto" if s.aberto else "abre", s.falta])
	print("TESTE eventos %d: %s" % [eventos.size(), l])
	queue_redraw()


func _paginas() -> int:
	return maxi(1, ceili(eventos.size() / float(POR_PAGINA)))


func _process(d: float) -> void:
	if not visible:
		return
	_relogio += d
	if _relogio >= 1.0:   # a contagem anda de segundo em segundo
		_relogio = 0.0
		queue_redraw()


# aberto agora? quantos segundos faltam (pra fechar, se aberto; pra abrir, se nao) e a hora do proximo inicio (UTC, unix)
func situacao(e: Dictionary) -> Dictionary:
	var agora: int = agora_de.call()
	var dia := agora - agora % 86400
	var seg := agora % 86400
	for h in e.horas:
		var ini: int = h * 60
		if seg >= ini and seg < ini + e.duracao * 60:
			return {"aberto": true, "falta": ini + e.duracao * 60 - seg, "proximo": dia + ini}
	var prox := -1
	for h in e.horas:
		if h * 60 > seg:
			prox = dia + h * 60
			break
	if prox < 0 and not e.horas.is_empty():
		prox = dia + 86400 + e.horas[0] * 60
	return {"aberto": false, "falta": maxi(0, prox - agora), "proximo": prox}


static func relogio(s: int) -> String:
	return "%02d : %02d : %02d" % [s / 3600, (s / 60) % 60, s % 60]


func _rect(i: int) -> Rect2:
	return Rect2(MARGEM + (i % 2) * (CARTAO.x + VAO), TITULO + TOPO + int(i / 2) * (CARTAO.y + VAO), CARTAO.x, CARTAO.y)


func _conteudo() -> void:
	var ouro: Color = TemaJoia.OURO if TemaJoia.ligado() else Color8(255, 204, 26)
	var agora: int = agora_de.call()
	texto(Vector2(MARGEM, TITULO + 3), "Hora de Brasilia: %s" % Time.get_time_string_from_unix_time(agora + FUSO), ouro, false, L - MARGEM * 2)
	if not _carregou:
		texto(Vector2(MARGEM, TITULO + TOPO + 10), "Carregando os horarios...", TemaJoia.APAGADO, false, L - MARGEM * 2)
	elif eventos.is_empty():
		texto(Vector2(MARGEM, TITULO + TOPO + 10), "Nenhum evento com horario no servidor agora.", TemaJoia.APAGADO, false, L - MARGEM * 2)
	var f := get_theme_default_font()
	var nivel: int = nivel_de.call()
	for i in POR_PAGINA:
		var k := pagina * POR_PAGINA + i
		if k >= eventos.size():
			break
		_cartao(_rect(i), eventos[k], nivel, f)
	var y := A - PE + 8
	botao("antes", Rect2(MARGEM, y, 24, 16), "<", pagina > 0)
	texto(Vector2(MARGEM + 30, y + 2), "Pagina %d de %d" % [pagina + 1, _paginas()], TemaJoia.APAGADO.lightened(0.3), false, 100)
	botao("depois", Rect2(MARGEM + 130, y, 24, 16), ">", pagina < _paginas() - 1)
	botao("fechar", Rect2(L - MARGEM - 60, y, 60, 16), "Fechar")


func _cartao(r: Rect2, e: Dictionary, nivel: int, f: Font) -> void:
	var info: Array = EVENTOS.get(e.tipo, ["Evento", "", ""])
	var s := situacao(e)
	var sob := r.has_point(_mouse)
	draw_rect(r, Color8(6, 10, 18))
	# arte no alto do cartao, cortada no meio pra caber
	var arte := Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 74))
	if _artes.has(e.tipo):
		var tx: Texture2D = _artes[e.tipo]
		var ts := tx.get_size()
		var h := ts.x * arte.size.y / arte.size.x
		draw_texture_rect_region(tx, arte, Rect2(0, (ts.y - h) / 2, ts.x, h), Color(1, 1, 1) if sob or s.aberto else Color(0.82, 0.82, 0.86))
	# faixa escura embaixo da arte com o nome
	for j in 14:
		draw_rect(Rect2(arte.position.x, arte.end.y - 22 + j * 1.6, arte.size.x, 1.6), Color(0, 0, 0, 0.06 * j))
	texto(Vector2(arte.position.x + 6, arte.end.y - 16), info[0], Color.WHITE, true, arte.size.x - 60)
	# selo de aberto
	if s.aberto:
		var sr := Rect2(arte.end.x - 58, arte.position.y + 4, 54, 13)
		draw_rect(sr, Color8(20, 120, 50, 230))
		texto(Vector2(sr.position.x, sr.position.y + 1), "ABERTO", Color.WHITE, true, sr.size.x, HORIZONTAL_ALIGNMENT_CENTER, 8)
	# contagem
	var y := arte.end.y + 4
	_relogio_icone(Vector2(r.position.x + 9, y + 7))
	texto(Vector2(r.position.x + 18, y), ("Fecha em " if s.aberto else "Abre em ") + relogio(s.falta),
		Color8(120, 235, 140) if s.aberto else Color8(255, 210, 90), true, 130)
	texto(Vector2(r.end.x - 72, y), "%s, %d min" % [Time.get_time_string_from_unix_time(s.proximo + FUSO).left(5), e.duracao],
		TemaJoia.APAGADO.lightened(0.35), false, 66, HORIZONTAL_ALIGNMENT_RIGHT, 8)
	# nivel e cadeado
	y += 16
	var entra: bool = e.nivel_max <= 0 or (nivel >= e.nivel_min and nivel <= e.nivel_max)
	_cadeado(Vector2(r.position.x + 9, y + 7), entra)
	var faixa: String = "Todos os niveis" if e.nivel_max <= 0 else "Nivel %d a %d" % [e.nivel_min, e.nivel_max]
	texto(Vector2(r.position.x + 18, y), faixa, Color.WHITE if entra else TemaJoia.APAGADO, false, 80, HORIZONTAL_ALIGNMENT_LEFT, 8)
	texto(Vector2(r.position.x + 92, y), info[2], TemaJoia.APAGADO.lightened(0.25), false, r.size.x - 96, HORIZONTAL_ALIGNMENT_LEFT, 7)
	var borda := TemaJoia.OURO if sob else (Color8(40, 170, 80) if s.aberto else TemaJoia.OURO2)
	draw_rect(r, borda, false, 1.0)


func _relogio_icone(c: Vector2) -> void:
	draw_arc(c, 4.5, 0, TAU, 16, Color8(255, 210, 90), 1.2)
	draw_line(c, c + Vector2(0, -3), Color8(255, 210, 90), 1.0)
	draw_line(c, c + Vector2(2.5, 0), Color8(255, 210, 90), 1.0)


func _cadeado(c: Vector2, aberto: bool) -> void:
	var cor := Color8(230, 185, 80) if aberto else Color8(120, 120, 130)
	draw_rect(Rect2(c + Vector2(-4, -1), Vector2(8, 6)), cor)
	draw_arc(c + Vector2(0, -1), 2.8, PI, TAU if not aberto else TAU - 0.9, 10, cor, 1.3)


func _roda(_p: Vector2, passo: int) -> void:
	pagina = clampi(pagina + passo, 0, _paginas() - 1)
	queue_redraw()


func _apertou(nome: String) -> void:
	match nome:
		"antes":
			pagina = maxi(0, pagina - 1)
		"depois":
			pagina = mini(_paginas() - 1, pagina + 1)
		"fechar":
			fechar()
	queue_redraw()
