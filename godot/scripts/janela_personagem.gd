class_name JanelaPersonagem
extends Control
# Janela do personagem do MU S6 (CNewUICharacterInfoWindow, tecla C): 190 x 429 na tela de 640,
# colada na direita (ou do lado do inventario, se ele estiver aberto). Nome e classe no topo,
# quadro com nivel, pontos e experiencia, e uma caixa por atributo (STR, AGI, STA, ENG e, no
# Dark Lord, Command) com os numeros que o cliente calcula embaixo. Com ponto sobrando, cada
# caixa ganha o botao +, que abre a caixa de quantos pontos (jogo.gd: 1 vai no C1 F3 06 do
# original, mais de 1 no /add do OpenMU).

signal abrir_quests                # o botao de quest abre a janela T
signal abrir_master                # o botao master abre a janela A
signal abrir_pet                   # o botao pet abre a janela do pet (Dark Horse e Dark Raven)
signal adicionar(atributo: int)   # 0 forca, 1 agilidade, 2 vitalidade, 3 energia, 4 comando
signal quantos(atributo: int)     # o + foi clicado: o jogo pergunta quantos pontos

const PASTA := "res://dados/hud/"
const L := 190.0
const A := 429.0
const ALTURAS := [120, 175, 240, 295, 350]     # HEIGHT_STRENGTH ... HEIGHT_CHARISMA
const NOMES_CLASSE := ["Dark Wizard", "Dark Knight", "Fairy Elf", "Magic Gladiator", "Dark Lord", "Summoner", "Rage Fighter"]
const AMARELO := Color8(230, 230, 0)
const LARANJA := Color8(255, 138, 0)
const AZUL := Color8(76, 197, 254)

var eu := {}            # nome, classe, nivel, pontos, exp, exp_prox, forca, agilidade, vitalidade, energia,
                        # comando, vida, vida_max, mana, mana_max
var equip := {}         # slot -> item (sem inventario, nos testes)
var inventario: Control # pra ficar do lado dele quando os dois estao abertos
var esperando := false  # mandei o ponto e o servidor ainda nao respondeu
var colecoes := {}      # bonus das colecoes completas por tipo (JanelaColecoes.soma, 12/11)
var alma := {}          # bonus da alma por tipo (JanelaAlma.soma, 12/11, rodada 28)
var _tex := {}
var _esc := 1.0
var _mouse := Vector2(-100, -100)
var _apertado := -1


func _ready() -> void:
	for n in ["inv_fundo", "inv_topo", "inv_esq", "inv_dir", "inv_baixo", "inv_sair", "tab_ce", "tab_cd", "tab_be",
			"tab_bd", "tab_c", "tab_b", "tab_e", "tab_d", "cha_caixa", "cha_mais", "cha_quest", "cha_pet", "cha_master"]:
		_tex[n] = HudMu.peca(PASTA + n + ".png")
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	visible = false


func _ajustar() -> void:
	var v := get_viewport_rect().size
	var barra := HudMu.altura() * v.x / 640.0
	_esc = minf(v.x / 640.0, (v.y - barra) / A)
	scale = Vector2(_esc, _esc)
	size = Vector2(L, A)
	var lado := 2.0 if inventario and inventario.visible else 1.0
	position = Vector2(v.x - L * _esc * lado, 0)
	queue_redraw()


func alternar() -> void:
	visible = not visible
	_ajustar()
	print("TESTE janela C aberta %s em %s escala %s pontos %s" % [visible, global_position, _esc, eu.get("pontos")])


func classe_base() -> int:
	return clampi(int(eu.get("classe", 0)) >> 2, 0, 6)


# --- contas do cliente (CHARACTER_MACHINE em ZzzInfomation.cpp) -----------------

func _equip() -> Dictionary:
	return inventario.itens if inventario and "itens" in inventario else equip


# status que os itens vestidos dao (o servidor soma no Total*): Excellent Bonus Options e o "All stats +200" da bota +14
# [forca, agilidade, vitalidade, energia, comando]
func status_itens() -> Array:
	var r := [0, 0, 0, 0, 0]
	var e := _equip()
	for s in range(0, 12) + [237, 238, 239]:
		if not e.has(s) or int(e[s].get("durabilidade", 0)) <= 0:
			continue
		var it: Dictionary = e[s]
		for x in DicaItem.bonus_excelente(it):
			if x[0] == DicaItem.BONUS_TODOS:
				for i in 5:
					r[i] += x[2]
			else:
				r[x[0]] += x[2]
		if DicaItem.tipo_bonus(it) == "bota" and int(it.get("nivel", 0)) >= 14:
			for i in 5:
				r[i] += 200
	return r


# status com o que os itens dao (o que o servidor usa nas contas)
func st(k: String) -> int:
	var i := ["forca", "agilidade", "vitalidade", "energia", "comando"].find(k)
	return int(eu.get(k, 0)) + (status_itens()[i] if i >= 0 else 0) + (int(alma.get("status", 0)) if i >= 0 else 0)


func _arma() -> Array:
	var a := [0, 0, 0]   # dano min, dano max, velocidade
	for s in [0, 1]:
		if _equip().has(s):
			var n := DicaItem.numeros(_equip()[s])
			if n.dano_max > a[1]:
				a[0] = n.dano_min
				a[1] = n.dano_max
			var p: Dictionary = DicaItem._bmd.get(ItensMU.chave(_equip()[s]), {})
			a[2] = maxi(a[2], int(p.get("velocidade", 0)))
	return a


# brincos vestidos (237 e 238): dano min e max (fisico, magico e maldicao) e defesa, como o servidor soma
func brincos() -> Vector3i:
	var b := Vector3i.ZERO
	for s in [237, 238]:
		if _equip().has(s) and int(_equip()[s].get("durabilidade", 0)) > 0:
			var v: Array = DicaItem.BRINCOS.get(ItensMU.chave(_equip()[s]), [0, 0, 0])
			b += Vector3i(v[0], v[1], v[2])
	return b


func _arco() -> bool:
	for s in [0, 1]:
		if _equip().has(s) and int(_equip()[s].grupo) == 4 and int(_equip()[s].numero) not in [7, 15]:
			return true   # arco ou besta (a flecha e a virote nao contam)
	return false


func dano() -> Vector2i:
	var f: int = st("forca")
	var g: int = st("agilidade")
	var e: int = st("energia")
	var v: int = st("vitalidade")
	var r: Vector2i
	if _arco():
		r = Vector2i(g / 7 + f / 14, g / 4 + f / 8)
	else:
		match classe_base():
			2, 5: r = Vector2i((f + g) / 7, (f + g) / 4)
			1: r = Vector2i(f / 6, f / 4)
			3: r = Vector2i(f / 6 + e / 12, f / 4 + e / 9)
			4: r = Vector2i(f / 7 + e / 14, f / 5 + e / 10)
			6: r = Vector2i(f / 7 + v / 15, f / 5 + v / 12)
			_: r = Vector2i(f / 8, f / 4)
	var a := _arma()
	var b := brincos()
	var s := int(alma.get("dano", 0))   # alma: soma no dano base, minimo e maximo
	return r + Vector2i(a[0] + b.x + s, a[1] + b.y + s)


func taxa_ataque() -> int:
	var n: int = eu.get("nivel", 1)
	var f: int = st("forca")
	var g: int = st("agilidade")
	match classe_base():
		4: return n * 5 + g * 5 / 2 + f / 6 + int(st("comando")) / 10
		6: return n * 3 + g * 5 / 4 + f / 6
	return n * 5 + g * 3 / 2 + f / 4


func defesa() -> int:
	var g: int = st("agilidade")
	var d: int
	match classe_base():
		2: d = g / 10
		1, 5: d = g / 3
		0: d = g / 4
		4: d = g / 7
		6: d = g / 8
		_: d = g / 5
	for s in range(1, 8):
		if _equip().has(s):
			d += DicaItem.numeros(_equip()[s]).defesa
	for s in range(0, 12) + [237, 238, 239]:
		if _equip().has(s):
			d += DicaItem.defesa_nivel(_equip()[s])   # bonus de +13 e +14
	return d + brincos().z + int(alma.get("def", 0))


func taxa_defesa() -> int:
	var g: int = st("agilidade")
	match classe_base():
		2, 5: return g / 4
		4: return g / 7
		6: return g / 10
	return g / 3


# a que a janela mostra: magia pro Wizard e o Summoner (NewUICharacterInfoWindow), ataque pros outros
func velocidade() -> int:
	return vel_magia() if classe_base() in [0, 5] else vel_ataque()


# AttackSpeed e MagicSpeed como o OpenMU (CharacterClasses: agilidade / divisor da classe) mais o
# AttackSpeedAny dos itens: armas somadas (duas = metade, AttackSpeedByWeapon x 0,5), a da luva e
# a opcao excelente de velocidade (bit 4) na arma ou no pendente, pelo tier (+15 a +40)
const DIV_ATAQUE := [20, 15, 50, 15, 10, 20, 9]
const DIV_MAGIA := [10, 20, 50, 20, 10, 20, 9]


func vel_ataque() -> int:
	return int(st("agilidade")) / DIV_ATAQUE[classe_base()] + _vel_itens() + int(colecoes.get("vel", 0))


func vel_magia() -> int:
	return int(st("agilidade")) / DIV_MAGIA[classe_base()] + _vel_itens() + int(colecoes.get("vel", 0))


func _vel_itens() -> int:
	var armas := 0
	var n := 0
	var v := 0
	for s in [0, 1, 5, 9]:
		if not _equip().has(s):
			continue
		var it: Dictionary = _equip()[s]
		var p: Dictionary = DicaItem._bmd.get(ItensMU.chave(it), {})
		var vel := int(p.get("velocidade", 0))
		if s <= 1 and vel > 0:
			armas += vel
			n += 1
		elif s == 5:
			v += vel
		if (s <= 1 and int(it.grupo) <= 5 or s == 9) and int(it.get("exc", 0)) & 4:
			v += DicaItem.valor_tier(it, 2)
	return v + (armas / 2 if n == 2 else armas)


# --- desenho -----------------------------------------------------------------------

func _draw() -> void:
	draw_texture_rect(_tex.inv_fundo, Rect2(0, 0, L, A), false)
	draw_texture_rect(_tex.inv_topo, Rect2(0, 0, 190, 64), false)
	draw_texture_rect(_tex.inv_esq, Rect2(0, 64, 21, 320), false)
	draw_texture_rect(_tex.inv_dir, Rect2(L - 21, 64, 21, 320), false)
	draw_texture_rect(_tex.inv_baixo, Rect2(0, A - 45, 190, 45), false)
	var f := get_theme_default_font()
	var c := classe_base()
	_texto(HudMu.fonte_titulo(f), Vector2(0, 21), str(eu.get("nome", "")), L, 11, HudMu.cor_titulo(Color8(200, 220, 255)), HudMu.tema == 0)
	_texto(f, Vector2(0, 36), "(%s)" % NOMES_CLASSE[c], L, 10, Color(1, 1, 1, 0.8))
	# quadro de cima
	draw_rect(Rect2(12, 48, 160, 66), Color(0, 0, 0, 0.5))
	_moldura(Rect2(12, 48, 165, 71))
	var pontos: int = eu.get("pontos", 0)
	_texto(f, Vector2(18, 67), DicaItem.t(200, [eu.get("nivel", 1)]), 0, 10, AMARELO, true, HORIZONTAL_ALIGNMENT_LEFT)
	if pontos > 0:
		_texto(f, Vector2(110, 67), DicaItem.t(217, [pontos]), 0, 10, LARANJA, true, HORIZONTAL_ALIGNMENT_LEFT)
	_texto(f, Vector2(18, 84), "Exp : %s/%s" % [eu.get("exp", 0), eu.get("exp_prox", 0)], 0, 9, Color.WHITE, false, HORIZONTAL_ALIGNMENT_LEFT)
	var falta: int = maxi(int(eu.get("exp_prox", 0)) - int(eu.get("exp", 0)), 0)
	_texto(f, Vector2(18, 97), "Falta pro nivel: %s" % ItemChao._milhar(falta), 0, 9, AZUL, false, HORIZONTAL_ALIGNMENT_LEFT)
	_texto(f, Vector2(18, 110), "Vida %d/%d  Mana %d/%d" % [eu.get("vida", 0), eu.get("vida_max", 0), eu.get("mana", 0), eu.get("mana_max", 0)],
		0, 9, AZUL, false, HORIZONTAL_ALIGNMENT_LEFT)
	# atributos
	var nomes := [DicaItem.t(166), DicaItem.t(167), DicaItem.t(169), DicaItem.t(168), DicaItem.t(1900)]
	var valores := [st("forca"), st("agilidade"), st("vitalidade"), st("energia"), st("comando")]
	for i in (5 if c == 4 else 4):
		var y: float = ALTURAS[i]
		draw_texture_rect(_tex.cha_caixa, Rect2(11, y, 170, 21), false)
		_texto(f, Vector2(12, y + 15), nomes[i], 74, 10, AMARELO, true)
		_texto(f, Vector2(86, y + 15), str(valores[i]), 86, 10, AZUL if valores[i] > int(eu.get(["forca", "agilidade", "vitalidade", "energia", "comando"][i], 0)) else AMARELO, true)
		if pontos > 0:
			var r := Rect2(160, y + 2, 16, 15)
			var fr := 1 if _apertado == i or (r.has_point(_mouse) and esperando) else 0
			draw_texture_rect_region(_tex.cha_mais, r, Rect2(0, 15 * fr, 16, 15),
				Color(1, 1, 1, 0.5) if esperando else (Color(1.2, 1.2, 1.0) if r.has_point(_mouse) else Color.WHITE))
	var linhas := _linhas(c)
	for i in linhas.size():
		var y0: float = ALTURAS[i] + 34
		for j in linhas[i].size():
			_texto(f, Vector2(20, y0 + 13 * j), linhas[i][j], 0, 9, Color.WHITE, false, HORIZONTAL_ALIGNMENT_LEFT)
	# bonus das colecoes (rodada 27): uma linha acima dos botoes
	if colecoes:
		var partes := []
		for t in colecoes:
			partes.append(JanelaColecoes.texto_bonus({"tipo": t, "valor": colecoes[t]}, true))
		_texto(f, Vector2(0, 388), "Colecoes: " + " · ".join(partes), L, 8, Color8(230, 200, 120))
	# alma (rodada 28): o primeiro bonus, o resto contado
	if alma:
		var partes := []
		for t in alma:
			if partes.size() < 1:
				partes.append(JanelaAlma.texto_bonus(t, alma[t]))
		if alma.size() > 1:
			partes.append("mais %d no F10" % (alma.size() - 1))
		_texto(f, Vector2(0, 378 if colecoes else 388), "Alma: " + " · ".join(partes), L, 8, Color8(150, 200, 255))
	# botoes de baixo: fechar, quest, pet, master
	var bx := [13, 50, 87, 124]
	var bt := ["inv_sair", "cha_quest", "cha_pet", "cha_master"]
	for i in (4 if JanelaMaster.LIGADA else 3):   # master desligada: o botao some
		var r := Rect2(bx[i], 392, 36, 29)
		draw_texture_rect_region(_tex[bt[i]], r, Rect2(0, 29 * (1 if r.has_point(_mouse) else 0), 36, 29))
	if Rect2(13, 392, 36, 29).has_point(_mouse):
		_texto(f, Vector2(_mouse.x - 30, _mouse.y - 6), "Fechar (C)", 0, 9, Color.WHITE, false, HORIZONTAL_ALIGNMENT_LEFT)


func _linhas(c: int) -> Array:
	var d := dano()
	var forca := [DicaItem.t(203, [d.x, d.y, taxa_ataque()])]
	var agi := [DicaItem.t(208, [defesa(), taxa_defesa()]), DicaItem.t(64, [velocidade()])]
	var vit := [DicaItem.t(211, [eu.get("vida", 0), eu.get("vida_max", 0)])]
	var ene := [DicaItem.t(213, [eu.get("mana", 0), eu.get("mana_max", 0)])]
	var e: int = st("energia")
	if c in [0, 3, 5]:
		var b := brincos()
		ene.append(DicaItem.t(216, [e / 9 + b.x, e / 4 + b.y]))
	match c:
		1: ene.append(DicaItem.t(582, [200 + e / 10]))
		3: ene.append(DicaItem.t(582, [200]))
		4: ene.append(DicaItem.t(582, [200 + e / 20]))
	return [forca, agi, vit, ene]


func _moldura(r: Rect2) -> void:
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x - 14
	var y1 := r.end.y - 14
	draw_texture_rect(_tex.tab_c, Rect2(x0 + 14, y0, x1 - x0 - 14, 14), false)
	draw_texture_rect(_tex.tab_b, Rect2(x0 + 14, y1, x1 - x0 - 14, 14), false)
	draw_texture_rect(_tex.tab_e, Rect2(x0, y0 + 14, 14, y1 - y0 - 14), false)
	draw_texture_rect(_tex.tab_d, Rect2(x1, y0 + 14, 14, y1 - y0 - 14), false)
	draw_texture_rect(_tex.tab_ce, Rect2(x0, y0, 14, 14), false)
	draw_texture_rect(_tex.tab_cd, Rect2(x1, y0, 14, 14), false)
	draw_texture_rect(_tex.tab_be, Rect2(x0, y1, 14, 14), false)
	draw_texture_rect(_tex.tab_bd, Rect2(x1, y1, 14, 14), false)


func _texto(f: Font, p: Vector2, t: String, largura: float, tam: int, cor: Color, negrito := false,
		al := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var w := largura if largura > 0 else -1.0
	draw_string_outline(f, p, t, al, w, tam, 2, Color(0, 0, 0, 0.9))
	draw_string(f, p, t, al, w, tam, cor)
	if negrito:
		draw_string(f, p + Vector2(0.5, 0), t, al, w, tam, cor)


# --- mouse -----------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
		queue_redraw()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_mouse = ev.position
		if ev.pressed:
			_clique(ev.position)
		else:
			_apertado = -1
		accept_event()
		queue_redraw()
	elif ev is InputEventMouseButton:
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse = Vector2(-100, -100)
		_apertado = -1
		queue_redraw()


func _clique(p: Vector2) -> void:
	if Rect2(13, 392, 36, 29).has_point(p) or Rect2(160, 2, 26, 22).has_point(p):
		alternar()
		return
	if Rect2(50, 392, 36, 29).has_point(p):
		alternar()
		abrir_quests.emit()
		return
	if Rect2(87, 392, 36, 29).has_point(p):
		abrir_pet.emit()
		return
	if JanelaMaster.LIGADA and Rect2(124, 392, 36, 29).has_point(p):
		abrir_master.emit()
		return
	if int(eu.get("pontos", 0)) <= 0 or esperando:
		return
	for i in (5 if classe_base() == 4 else 4):
		if Rect2(160, ALTURAS[i] + 2, 16, 15).has_point(p):
			_apertado = i
			quantos.emit(i)
			return


# o OpenMU so responde F3 06 quando aceita; quando recusa (sem pontos, atributo que a classe
# nao tem) manda so a mensagem azul. Sem resposta em 2 s, o + volta a funcionar.
func _desistir() -> void:
	await get_tree().create_timer(2.0).timeout
	if esperando:
		esperando = false
		queue_redraw()


# resposta do servidor (F3 06): soma 1 no atributo e tira 1 dos pontos
func resposta(ok: bool, atributo: int) -> void:
	esperando = false
	if ok:
		var k: String = ["forca", "agilidade", "vitalidade", "energia", "comando"][clampi(atributo, 0, 4)]
		eu[k] = int(eu.get(k, 0)) + 1
		eu.pontos = maxi(int(eu.get("pontos", 0)) - 1, 0)
	queue_redraw()
