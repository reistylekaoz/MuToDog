class_name JanelaBuffs
extends Control
# Os buffs e debuffs em mim (CNewUIBuffWindow do cliente S6), na tela de referencia 640x480: o cliente usa
# icones de 20x28 a partir de (220, 15), passo 25; aqui 75% disso (pedido do Murilo, 03/11: estavam grandes):
# 15x21 a partir de (220, 12), passo 19 na linha e 25 entre linhas, 8 por linha; com janela aberta na
# direita a fila anda pra esquerda. Ordem: buffs do maior pro menor, depois os debuffs do menor pro maior.
# Mouse em cima: nome em azul, descricao em branco ('/' quebra a linha) e, se o buff tem tempo, quanto falta em roxo.
# No HUD remaster (HudMu.remaster) a fila fica solta em cima da barra de baixo, colada no orbe de vida, como no
# MuDream (print do Murilo, 03/11): icones de 13x18, passo 15, 16 por linha (ate o lugar das funcoes futuras),
# a segunda linha sobe; no maximo 32.
# Nome, descricao e icone vem do BuffEffect_eng.bmd (ferramentas/dados_buff.py -> dados/buffs.json, hud/buff1 e buff2).

const PASTA := "res://dados/hud/"
# o cliente nao desenha 83, 84, 85 e 120; os outros sao celulas vazias da folha de icones (so o numero escrito)
const ESCONDIDOS := [83, 84, 85, 120, 7, 12, 13, 19, 20, 27, 28, 32, 33, 59, 60, 62, 63, 64, 66, 67, 68, 69, 70]
const BASE := {135: 8, 136: 8, 138: 82, 139: 82, 148: 5, 149: 5, 140: 4, 143: 6, 180: 30}   # o mais forte usa o icone do base
const TAM := Vector2(15, 21)
const PASSO := Vector2(19, 25)
const TOPO := 12.0
const BARRA_X := 136.0          # remaster: comeco da fila na tela de 640
const BARRA_TAM := Vector2(13, 18)
const BARRA_PASSO := 15.0
const BARRA_LINHA := 16
const BARRA_MAX := 32
const DREAM_X := 207.0          # dream (06/11): a fila sai da gema de vida e para antes do + dos pontos
const DREAM_LINHA := 12         # 12/11 o + dos pontos foi pra x 391 (Reset do lado): com 13 a fila passava por cima
const BARRA_SOBRA := 50.0        # quanto a janela passa da barra pra cima (2 linhas de buff)
const GS := -1     # buff do gear score total (05/11): fica sempre, na frente da fila, icone desenhado aqui
const COL := -2    # buff das colecoes (12/11): aparece com 1 set completo, do lado do GS, com a soma dos bonus
const VIP := 180   # buff do Gold Channel Ticket (so no servidor daqui): icone do Seal of Wealth com "VIP" escrito
# so os buffs de item mostram o tempo (IsBuffTimeVisible do cliente)
const COM_TEMPO := [[29, 31], [35, 54], [78, 80], [82, 82], [87, 97], [99, 103], [112, 114], [119, 119], [121, 121], [180, 180]]

static var dados := {}

var buffs := {}        # efeito -> fim em ms (Time.get_ticks_msec), 0 = sem tempo conhecido
var livre := 640.0     # quanto da tela de 640 as janelas da direita deixam
var _tex := {}
var _esc := 1.0
var _mouse := Vector2(-100, -100)
var inventario = null  # Inventario (jogo.gd): de onde sai o gear score do que esta vestido
var gear_score := 0
var _gs_conta := 0
var colecoes := {}     # colecao -> mascara (o FB 40, jogo.gd): a soma dos completos vai na dica do COL


static func carregar() -> void:
	if dados.is_empty() and FileAccess.file_exists("res://dados/buffs.json"):
		dados = JSON.parse_string(FileAccess.get_file_as_string("res://dados/buffs.json"))


static func nome(e: int) -> String:
	carregar()
	return dados.get(str(e), {}).get("nome", "Efeito %d" % e)


static func debuff(e: int) -> bool:
	carregar()
	return dados.get(str(e), {}).get("debuff", false)


func _ready() -> void:
	carregar()
	_tex.buff1 = HudMu.peca(PASTA + "buff1.png")
	_tex.buff2 = HudMu.peca(PASTA + "buff2.png")
	_tex.gs = load("res://icones/hud/buff_gs.png")          # ferramentas/icones/icones_hud.py
	_tex.col = load("res://icones/hud/buff_colecao.png")
	mouse_filter = Control.MOUSE_FILTER_PASS
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var v := get_viewport_rect().size
	_esc = v.x / 640.0
	scale = Vector2(_esc, _esc)
	if HudMu.remaster():
		size = Vector2(640, HudMu.altura() + BARRA_SOBRA)
		position = Vector2(0, v.y - (HudMu.altura() + BARRA_SOBRA) * _esc)
	else:
		size = Vector2(640, 200)
		position = Vector2.ZERO
	queue_redraw()


func por(e: int, segundos := 0) -> void:
	buffs[e] = Time.get_ticks_msec() + segundos * 1000 if segundos > 0 else 0
	queue_redraw()


func tirar(e: int) -> void:
	buffs.erase(e)
	queue_redraw()


func limpar() -> void:
	buffs.clear()
	queue_redraw()


# os que aparecem, na ordem do cliente
func lista() -> Array:
	var bons := []
	var ruins := []
	for e: int in buffs:
		if e in ESCONDIDOS or not dados.has(str(e)):
			continue
		(ruins if debuff(e) else bons).append(e)
	bons.sort()
	bons.reverse()
	ruins.sort()
	var l := bons + ruins
	if not JanelaColecoes.soma(colecoes).is_empty():
		l.push_front(COL)
	if gear_score > 0:
		l.push_front(GS)
	if HudMu.dream():
		return l.slice(0, DREAM_LINHA * 2)
	return l.slice(0, BARRA_MAX) if HudMu.remaster() else l


func _x0() -> float:
	if livre >= 640.0:
		return 220.0
	if livre >= 450.0:
		return 125.0
	if livre >= 373.0:
		return 86.0
	return 30.0


func _rect(i: int) -> Rect2:
	if HudMu.dream():
		return Rect2(DREAM_X + (i % DREAM_LINHA) * BARRA_PASSO, HudMu.Y_FILA_D - (i / DREAM_LINHA) * 20.0 - HudMu.RT + BARRA_SOBRA,
			BARRA_TAM.x, BARRA_TAM.y)
	if HudMu.remaster():
		return Rect2(BARRA_X + (i % BARRA_LINHA) * BARRA_PASSO, HudMu.Y_FILA - (i / BARRA_LINHA) * 20.0 - HudMu.RT + BARRA_SOBRA,
			BARRA_TAM.x, BARRA_TAM.y)
	return Rect2(_x0() + (i % 8) * PASSO.x, TOPO + (i / 8) * PASSO.y, TAM.x, TAM.y)


func _has_point(p: Vector2) -> bool:
	for i in lista().size():
		if _rect(i).has_point(p):
			return true
	return false


static func tempo_visivel(e: int) -> bool:
	for f in COM_TEMPO:
		if e >= f[0] and e <= f[1]:
			return true
	return false


# "1 Hour 20 Minute"; menos de um minuto: o texto 2308 do cliente
static func tempo(segundos: int) -> String:
	if segundos < 60:
		return DicaItem.t(2308)
	var d := segundos / 86400
	var h := (segundos / 3600) % 24
	var m := (segundos / 60) % 60
	var p := []
	if d > 0:
		p.append("%d %s" % [d, DicaItem.t(2298)])
	if h > 0:
		p.append("%d %s" % [h, DicaItem.t(2299)])
	if m > 0:
		p.append("%d %s" % [m, DicaItem.t(2300)])
	return " ".join(p)


func linhas_dica(e: int) -> Array:
	if e == GS:
		return DicaItem.linhas_bonus_gs(gear_score)
	if e == COL:
		return linhas_colecoes(colecoes)
	var d: Dictionary = dados.get(str(e), {})
	var l := [{"t": d.get("nome", "Efeito %d" % e), "cor": DicaItem.AZUL, "negrito": true}]
	for t: String in str(d.get("descricao", "")).split("/", false):
		l.append({"t": t.strip_edges(), "cor": DicaItem.BRANCO})
	var fim: int = buffs.get(e, 0)
	if fim > 0 and tempo_visivel(e):
		var falta := maxi((fim - Time.get_ticks_msec()) / 1000, 0)
		l.append({"t": DicaItem.t(2533).replace("%s", tempo(falta)), "cor": DicaItem.ROXO})
	return l


# a dica do buff das colecoes: os sets completos e quanto o personagem ganha somado
static func linhas_colecoes(est: Dictionary) -> Array:
	var sets := JanelaColecoes.lista().filter(func(c): return JanelaColecoes.completa(c, int(est.get(int(c.id), 0))))
	var l := [DicaItem._linha("Collection Bonus", DicaItem.COR_BASE_SCORE, true), DicaItem._vazia(),
		DicaItem._linha("Sets completos: %d de %d" % [sets.size(), JanelaColecoes.lista().size()], DicaItem.AMARELO)]
	var s := JanelaColecoes.soma(est)
	for t: String in s:
		l.append(DicaItem._linha(JanelaColecoes.texto_bonus({"tipo": t, "valor": s[t]}), DicaItem.GS_VERDE))
	l.append(DicaItem._vazia())
	for c in sets:
		l.append(DicaItem._linha("%s: %s" % [c.nome, JanelaColecoes.texto_bonus(c.bonus, true)], DicaItem.BRANCO))
	return l


func _process(_dt: float) -> void:
	var agora := Time.get_ticks_msec()
	if inventario != null and agora >= _gs_conta:
		_gs_conta = agora + 500
		var t := DicaItem.gear_score_total(inventario.itens)
		if t != gear_score:
			gear_score = t
			print("TESTE gear score %d" % t)
			queue_redraw()
	for e: int in buffs.keys():
		if buffs[e] > 0 and agora > buffs[e] + 3000:
			buffs.erase(e)   # o servidor manda o fim; isto so limpa se o aviso nao veio
	if visible and not buffs.is_empty():
		queue_redraw()


func _draw() -> void:
	var l := lista()
	var sob := -1
	for i in l.size():
		var e: int = BASE.get(l[i], l[i])
		var r := _rect(i)
		if l[i] == GS or l[i] == COL:
			draw_texture_rect(_tex.gs if l[i] == GS else _tex.col, r, false)
			if r.has_point(_mouse):
				sob = i
			continue
		var av := HudMu.icone_avulso("buff", e)   # Meshy (13/11): os que nao tem celula na folha
		if av != null:
			draw_texture_rect(av, r, false)
		else:
			var folha: Texture2D = _tex.buff1 if e < 81 else _tex.buff2
			var k := (e - 1) if e < 81 else (e - 81)
			draw_texture_rect_region(folha, r, Rect2((k % 10) * 20, (k / 10) * 28, 20, 28))
		if l[i] == VIP:
			var f := get_theme_default_font()
			var fs := maxi(int(7 * r.size.x / 20.0), 6)
			draw_string_outline(f, Vector2(r.position.x, r.end.y - 2), "VIP", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, 3, Color.BLACK)
			draw_string(f, Vector2(r.position.x, r.end.y - 2), "VIP", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color(1, 0.85, 0.3))
		if r.has_point(_mouse):
			sob = i
	if sob >= 0:
		DicaItem.mostrar(self, get_theme_default_font(), linhas_dica(l[sob]), _rect(sob))
	else:
		DicaItem.esconder(self)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse = Vector2(-100, -100)
		queue_redraw()
