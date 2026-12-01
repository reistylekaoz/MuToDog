class_name JanelaAlma
extends JanelaMU
# Alma (12/11, rodada 28, no jeito do Soul System da MuDream): cada reset da pontos de alma, que vao em 16 elementos
# (4 abas de 4: Ataque, Defesa, Suporte, Diversos), ate 100 em cada. Cada ponto soma o bonus do elemento e aos 40, 70
# e 100 pontos liga um bonus extra (vale o maior alcancado). Refazer devolve tudo e custa zen ou Jewel of Bless.
# Numeros do dados/alma.json (ferramentas/alma.py gera ele e o do servidor). Estado pelo C2 FB 50 (Alma.cs);
# +1 e +10 mandam o FB 51, Refazer o FB 52. Abre pelo F10 (item Alma).

signal por(elemento: int, qtd: int)
signal refazer(joias: bool)

const VERDE := Color8(120, 230, 120)
const VERMELHO := Color8(255, 110, 90)
const APAGADO := Color8(120, 115, 105)
const JOIA := [14, 13]              # Jewel of Bless

static var _dados := {}
static var _tex := {}

var total := 0            # pontos ganhos (C2 FB 50)
var livres := 0
var pontos := []          # 16 x pontos
var aba := 0
var mochila := {}         # slot -> item (Inventario.itens), pra contar as joias
var zen_meu := 0
var confirmando := false


func _init() -> void:
	super("Alma", 604, 442)
	pontos.resize(16)
	pontos.fill(0)


static func dados() -> Dictionary:
	if _dados.is_empty():
		var f := FileAccess.open("res://dados/alma.json", FileAccess.READ)
		if f:
			_dados = JSON.parse_string(f.get_as_text())
	return _dados


static func icone(i: int) -> Texture2D:
	if not _tex.has(i):
		var c := "res://icones/alma/%d.png" % i
		_tex[i] = load(c) if ResourceLoader.exists(c) else null
	return _tex[i]


# 12, 0.1, 0.025 sem zero sobrando
static func numero(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return BarraBoss.milhar(int(roundf(v)))
	var s := "%.3f" % v
	while s.ends_with("0"):
		s = s.substr(0, s.length() - 1)
	return s.replace(".", ",")


# "Dano min. e max. +480" ou "Chance de dano excelente +2,5%"
static func texto_bonus(tipo: String, valor: float) -> String:
	var t: Array = dados().get("tipos", {}).get(tipo, [tipo, ""])
	return "%s +%s%s" % [t[0], numero(valor), t[1]]


# o que os pontos dao: [[tipo, valor]] do ponto e do maior marco alcancado (igual o Alma.Efeito do servidor)
static func efeito(e: Dictionary, p: int) -> Array:
	if p <= 0:
		return []
	var r := [[e.tipo, float(e.por_ponto) * p]]
	var alcancado: Array = []
	for m: Array in e.marcos:
		if p >= int(m[0]):
			alcancado = m
	if alcancado:
		r.append([alcancado[1], float(alcancado[2])])
	return r


# a soma de tudo por tipo (janela C)
static func soma(pts: Array) -> Dictionary:
	var s := {}
	var els: Array = dados().get("elementos", [])
	for i in mini(els.size(), pts.size()):
		for x: Array in efeito(els[i], int(pts[i])):
			s[x[0]] = s.get(x[0], 0.0) + float(x[1])
	return s


func definir(t: int, l: int, p: Array) -> void:
	total = t
	livres = l
	pontos = p
	queue_redraw()


func abrir() -> void:
	centrar()
	visible = true
	confirmando = false
	trazer()
	queue_redraw()


func joias() -> int:
	var n := 0
	for k in mochila:
		var it: Dictionary = mochila[k]
		if k >= Inventario.MOCHILA and int(it.grupo) == JOIA[0] and int(it.numero) == JOIA[1]:
			n += maxi(1, int(it.get("durabilidade", 1)))
	return n


# a carta k da aba (o layout da Soul System da MuDream: 4 cartas altas lado a lado)
func _rect_carta(k: int) -> Rect2:
	var w := 132.0
	var gap := (L - 24 - 4 * w) / 3.0
	return Rect2(12 + k * (w + gap), TITULO + 36, w, 313)


func _rect_mais(k: int, qtd: int) -> Rect2:
	var c := _rect_carta(k)
	return Rect2(c.position.x + 12, c.end.y - 26, 50, 18) if qtd == 1 else Rect2(c.end.x - 62, c.end.y - 26, 50, 18)


# a moldura de ferro das janelas so como borda (o miolo fica com a arte)
static var _so_borda: StyleBoxTexture


static func _borda() -> StyleBoxTexture:
	if _so_borda == null:
		_so_borda = _peca9("jm_moldura", Vector4(8, 8, 8, 8))
		_so_borda.draw_center = false
	return _so_borda


static func _img(n: String) -> Texture2D:
	var c := "res://icones/alma/%s" % n
	if not _tex.has(c):
		_tex[c] = load(c) if ResourceLoader.exists(c) else null
	return _tex[c]


const COR_ARVORE := [Color8(255, 110, 90), Color8(110, 170, 255), Color8(120, 230, 130), Color8(255, 205, 100)]


func _conteudo() -> void:
	var d := dados()
	var arv: Array = d.get("arvores", ["Ataque", "Defesa", "Suporte", "Diversos"])
	# a arte do Meshy no fundo, escurecida
	var fundo := _img("fundo.jpg")
	var dentro := Rect2(MOLDURA, TITULO, L - 2 * MOLDURA, A - TITULO - MOLDURA)
	if fundo:
		draw_texture_rect(fundo, dentro, false, Color(0.72, 0.72, 0.78))
	draw_rect(dentro, Color(0, 0, 0, 0.15))
	for a in 4:
		botao("aba%d" % a, Rect2(12 + a * 96, TITULO + 6, 92, 22), arv[a])
		if a == aba:
			draw_rect(Rect2(14 + a * 96, TITULO + 27, 88, 2), COR_ARVORE[a])
	texto(Vector2(12, TITULO + 10), "Pontos livres: %s de %s" % [BarraBoss.milhar(livres), BarraBoss.milhar(total)],
		TemaJoia.OURO3 if livres > 0 else TemaJoia.TEXTO, true, L - 24, HORIZONTAL_ALIGNMENT_RIGHT, 11)
	var els: Array = d.get("elementos", [])
	for k in 4:
		if aba * 4 + k < els.size():
			_carta(k, els[aba * 4 + k], int(d.get("maximo", 100)))
	texto(Vector2(0, A - 62), "Cada reset da %d pontos. Aos 40, 70 e 100 pontos liga um bonus extra (vale o maior)." %
		int(d.get("pontos_por_reset", 10)), TemaJoia.APAGADO.lightened(0.45), false, L, HORIZONTAL_ALIGNMENT_CENTER, 9)
	var usados := 0
	for v in pontos:
		usados += int(v)
	botao("refazer", Rect2(14, A - 40, 108, 24), "Refazer", usados > 0)
	botao("fechar", Rect2(L - 106, A - 40, 92, 24), "Fechar")


func _carta(k: int, e: Dictionary, maximo: int) -> void:
	var i := aba * 4 + k
	var p := int(pontos[i]) if i < pontos.size() else 0
	var c := _rect_carta(k)
	var cor: Color = COR_ARVORE[aba]
	var sob := c.has_point(_mouse)
	var fundo := _img("carta_%d.jpg" % aba)
	if fundo:
		draw_texture_rect(fundo, c, false, Color(0.8, 0.8, 0.8) if not sob else Color.WHITE)
	draw_rect(c, Color(0, 0, 0, 0.12))
	draw_style_box(_borda(), c)
	if sob:
		draw_rect(c.grow(-3), Color(cor, 0.5), false, 1.0)
	var x0 := c.position.x
	var y0 := c.position.y
	texto(Vector2(x0, y0 + 9), e.nome, Color.WHITE, true, c.size.x, HORIZONTAL_ALIGNMENT_CENTER, 11)
	# o icone grande no aro de ouro
	var cx := x0 + c.size.x / 2
	var aro := _img("aro.png")
	var ic := icone(i)
	if p > 0:
		draw_circle(Vector2(cx, y0 + 62), 34, Color(cor, 0.22))
	if ic:
		draw_texture_rect(ic, Rect2(cx - 25, y0 + 37, 50, 50), false, Color.WHITE if p > 0 else Color(0.62, 0.62, 0.62))
	if aro:
		draw_texture_rect(aro, Rect2(cx - 35, y0 + 27, 70, 70), false)
	# o que da agora
	var ef := efeito(e, p)
	var t1 := texto_bonus(e.tipo, ef[0][1]) if p > 0 else texto_bonus(e.tipo, float(e.por_ponto))
	texto(Vector2(x0 + 4, y0 + 99), _quebra(t1)[0], VERDE if p > 0 else APAGADO, false, c.size.x - 8, HORIZONTAL_ALIGNMENT_CENTER, 8)
	texto(Vector2(x0 + 4, y0 + 109), _quebra(t1)[1] if _quebra(t1)[1] != "" else ("" if p > 0 else "por ponto"),
		VERDE if p > 0 else APAGADO, false, c.size.x - 8, HORIZONTAL_ALIGNMENT_CENTER, 8)
	# a barra vertical com os 3 marcos subindo (100 em cima)
	var bt := y0 + 142.0
	var bb := y0 + 250.0
	var bx := x0 + 20.0
	draw_rect(Rect2(bx - 1, bt - 1, 10, bb - bt + 2), Color(0, 0, 0, 0.75))
	var hp := (bb - bt) * p / float(maximo)
	if hp > 0:
		draw_rect(Rect2(bx, bb - hp, 8, hp), cor.darkened(0.15))
		draw_rect(Rect2(bx, bb - hp, 3, hp), Color(cor.lightened(0.5), 0.6))
		draw_rect(Rect2(bx - 3, bb - hp - 1, 14, 2), Color(1, 1, 0.85))
	var vale := -1
	for j in e.marcos.size():
		if p >= int(e.marcos[j][0]):
			vale = j
	var tipos: Dictionary = dados().get("tipos", {})
	var cad := _img("cadeado.png")
	for j in e.marcos.size():
		var m: Array = e.marcos[j]
		var my: float = bb - (bb - bt) * int(m[0]) / float(maximo)
		var aceso := p >= int(m[0])
		draw_rect(Rect2(bx - 2, my - 1, 12, 2), TemaJoia.OURO3 if aceso else APAGADO)
		var r := Rect2(bx + 16, my - 13, 26, 26)
		if aro:
			draw_texture_rect(aro, r.grow(3), false, Color.WHITE if aceso else Color(0.55, 0.55, 0.55))
		if ic:
			draw_texture_rect(ic, r.grow(-4), false, Color.WHITE if j == vale else (Color(0.85, 0.85, 0.85) if aceso else Color(0.6, 0.6, 0.6, 0.85)))
		if not aceso and cad:
			draw_texture_rect(cad, Rect2(r.end.x - 9, r.end.y - 11, 11, 13), false)
		var un: String = tipos.get(m[1], ["", ""])[1]
		var cor_m := TemaJoia.OURO3 if j == vale else (TemaJoia.TEXTO if aceso else APAGADO)
		texto(Vector2(bx + 46, my - 12), "%d pontos" % int(m[0]), cor_m, j == vale, -1, HORIZONTAL_ALIGNMENT_LEFT, 8)
		texto(Vector2(bx + 46, my - 1), "+%s%s" % [numero(float(m[2])), un], cor_m, j == vale, -1, HORIZONTAL_ALIGNMENT_LEFT, 9)
	if e.marcos:
		var nm: String = tipos.get(e.marcos[0][1], [""])[0]
		texto(Vector2(bx - 4, bb + 3), nm, APAGADO.lightened(0.2), false, c.size.x - 40, HORIZONTAL_ALIGNMENT_LEFT, 8)
	# pontos e botoes
	texto(Vector2(x0, y0 + 266), "%d / %d" % [p, maximo], TemaJoia.OURO3 if p >= maximo else Color.WHITE, true, c.size.x,
		HORIZONTAL_ALIGNMENT_CENTER, 12)
	botao("m%d_1" % i, _rect_mais(k, 1), "+1", livres > 0 and p < maximo)
	botao("m%d_10" % i, _rect_mais(k, 10), "+10", livres > 0 and p < maximo)


# texto em ate 2 linhas pela carta (corta no espaco do meio)
func _quebra(t: String) -> Array:
	if largura_texto(t) * 0.8 <= 120:
		return [t, ""]
	var meio := t.length() / 2
	var k := t.rfind(" ", meio + 4)
	if k < 0:
		return [t, ""]
	return [t.substr(0, k), t.substr(k + 1)]


func _por_cima() -> void:
	if not confirmando:
		return
	draw_rect(Rect2(MOLDURA, TITULO, L - 2 * MOLDURA, A - TITULO - MOLDURA), Color(0, 0, 0, 0.65))
	var r := Rect2((L - 300) / 2, 130, 300, 150)
	var fundo := _img("fundo.jpg")
	if fundo:
		draw_texture_rect_region(fundo, r, Rect2(200, 120, 300, 150), Color(0.4, 0.4, 0.45))
	if _caixa_dream == null:
		_caixa_dream = _peca9("jm_moldura", Vector4(8, 8, 8, 8))
	draw_style_box(_caixa_dream, r)
	var rf: Dictionary = dados().get("refazer", {"zen": 100000000, "joias": 10})
	texto(Vector2(r.position.x, r.position.y + 12), "Refazer a alma?", TemaJoia.TITULO, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 12)
	texto(Vector2(r.position.x, r.position.y + 30), "Todos os pontos voltam a ficar livres.", TemaJoia.TEXTO, false, r.size.x,
		HORIZONTAL_ALIGNMENT_CENTER, 9)
	var z := int(rf.zen)
	var nj := int(rf.joias)
	botao("sim_zen", Rect2(r.position.x + 30, r.position.y + 52, 240, 22), "Pagar %s zen" % BarraBoss.milhar(z), zen_meu >= z)
	botao("sim_joia", Rect2(r.position.x + 30, r.position.y + 80, 240, 22), "Pagar %d Jewel of Bless (tem %d)" % [nj, joias()], joias() >= nj)
	botao("nao", Rect2(r.position.x + 100, r.position.y + 116, 100, 22), "Cancelar")


func _apertou(nome: String) -> void:
	if confirmando:
		match nome:
			"sim_zen", "sim_joia":
				print("TESTE alma refazer %s" % nome)
				refazer.emit(nome == "sim_joia")
				confirmando = false
			"nao":
				confirmando = false
		queue_redraw()
		return
	if nome.begins_with("aba"):
		aba = int(nome.substr(3))
	elif nome.begins_with("m"):
		var p := nome.substr(1).split("_")
		print("TESTE alma poe %s em %s" % [p[1], p[0]])
		por.emit(int(p[0]), int(p[1]))
	elif nome == "refazer":
		confirmando = true
	elif nome == "fechar":
		fechar()
	queue_redraw()
