class_name HudMu
extends Control
# A barra de baixo do MU S6 (CNewUIMainFrameWindow do cliente), desenhada em
# coordenadas da tela de referencia 640x480 e esticada na largura da janela:
# moldura em 3 pecas, orbe de vida (x 158) e mana (x 437), SD (x 204) e AG (x 420)
# enchendo de baixo pra cima, numeros com a fonte do cliente, experiencia em 10
# partes (a barra enche a parte atual, o numero da direita diz em qual esta) e os
# botoes da direita. Passar o mouse mostra o valor, como no jogo.
# Estilo "remaster" (03/11, a proposta 3 escolhida pelo Murilo): orbes de vidro maiores com o liquido no nivel, SD e AG
# em arco em volta deles, um trilho de metal grafite com friso dourado no meio com as 10 skills, a fila de buffs
# (JanelaBuffs) e as casas das funcoes futuras logo acima da exp, pocoes do lado da vida e os botoes do lado da mana.
# 03/11 (2a volta, print do MuDream): buffs e funcoes futuras saem do trilho e ficam soltos em cima dele, buffs
# colados no orbe de vida e as casas futuras perto do orbe de mana; com o trilho livre as skills ficaram maiores.
# 04/11: moldura em 4x (ferramentas/hud/moldura.mjs: fundo e frente) e o que muda desenhado aqui no meio; texto na
# escala 1 (_soltar_textos) pra nao serrilhar, Cinzel nos numeros. ?hud=classico volta a moldura do S6.
# 06/11 estilo "dream" (o padrao; pedido do Murilo: a HUD do MuDream o mais perto possivel, medida nas prints dele
# em mu-ref/HUD_MUDREAM.md; arte nossa em ferramentas/hud/moldura_dream.mjs): losangos de cristal de vida e mana,
# SD e AG em 4 segmentos entre eles, 5 skills com pagina (1-5 / 6-0), a skill atual no meio, Q W E R, placas
# MU HELPER (liga e desliga) e LOJA, engrenagem (configurar o helper), + dos pontos e a exp fina no pe da tela.
# ?hud=remaster volta a de 03/11. remaster() responde "HUD nova" (dream ou remaster); dream() so a de 06/11.

signal botao(qual: String)
signal escolheu_skill(numero: int)
signal usar_atalho(i: int)

const PASTA := "res://dados/hud/"
const TOPO := 429.0            # onde a moldura comeca na tela de 480
const BOTOES := ["loja", "personagem", "inventario", "amigos", "menu"]
# remaster, na tela de referencia 640x480: a faixa vai de RT ate 480
const RT := 418.0
const ORBE_V := Vector2(100, 446)
const ORBE_M := Vector2(540, 446)
const RAIO := 28.0
const TRILHO := Rect2(132, 432, 376, 48)
const SLOT := 28.0
const PASSO_SLOT := 30.0
const X_SLOTS := 154.0         # 10 casas de 28 (passo 30), 6 de folga e a skill atual: centrado no trilho
const Y_SLOTS := 437.0
const Y_FILA := 412.0          # buffs (esquerda) e funcoes futuras (direita), soltos em cima do trilho
const FUTURAS := 6
const OURO := Color8(217, 180, 106)
const OURO2 := Color8(138, 106, 46)

# dream, na tela de referencia 640x480 (mesma faixa do remaster: de RT ate 480)
const GEMA_V := Vector2(184, 447)
const GEMA_M := Vector2(456, 447)
const GRX := 26.0
const GRY := 28.0
const BARRA_SD := Rect2(211, 439.6, 107, 4)
const BARRA_AG := Rect2(322, 439.6, 107, 4)
const Y_FILA_D := 417.5        # buffs, colados na gema de vida
const BOTOES_D := ["helper", "loja", "helper_config", "pontos", "agenda", "reset"]
const DICAS_D := {"helper": "MU Helper: liga e desliga (Home)", "loja": "MU Item Shop (X)",
	"helper_config": "Configurar o MU Helper (Z)", "pontos": "Pontos pra distribuir (C)", "agenda": "Horario dos eventos (H)", "reset": "Reset System"}
const CIANO := Color8(64, 196, 240)

static var estilo := "dream"   # "dream", "remaster" ou "classico"
# 08/11: arte da dream; "dream1" e a de 06/11 guardada de backup (?hud=dream1), "dream" a de metal gasto de 08/11
static var arte_dream := "dream"
# 14/11: o Tema 3 "Obsidiana e prata" e o padrao (aprovado pelo Murilo, ESTILO_HUD.md): pecas em dados/hud/tema3/
# (ferramentas/hud/tema_hud.mjs 3 e azul_eventos.py 3); o que faltar vem de janela/ (o azul de 09/11).
# ?tema=azul (ou --tema azul / 0) volta o azul; 1 e 2 (a proposta) so no editor, fora do export.
static var tema := 3
# [titulo, peso, texto, peso]; o tema 3 (e o azul) usam as fontes do projeto: Spectral SC SemiBold e Source Sans 3
# SemiBold (fontes/, OFL, so latin, MSDF); 1 e 2 em fontes/tema (fora do export)
const FONTES_TEMA := {1: ["tema/MarcellusSC-Regular.ttf", 0, "tema/FiraSans-Medium.ttf", 0],
	2: ["tema/IMFeENsc28P.ttf", 0, "tema/LibreBaskerville.ttf", 500], 3: ["SpectralSC-SemiBold.ttf", 0, "SourceSans3-SemiBold.ttf", 0],
	0: ["SpectralSC-SemiBold.ttf", 0, "SourceSans3-SemiBold.ttf", 0]}
static var _fontes_tema := {}


# HUD nova (dream ou remaster): chat, buffs e o tema Joia seguem por aqui
static func remaster() -> bool:
	return estilo != "classico"


static func dream() -> bool:
	return estilo == "dream"


# altura da barra na tela de 480: as janelas da direita e o chat param em cima dela
static func altura() -> float:
	return 480.0 - RT if remaster() else 51.0


# onde o chat (a caixa do Enter e o registro) para embaixo: no remaster, acima das 2 linhas de buff
static func topo_chat() -> float:
	if dream():
		return 404.0
	return Y_FILA - 22.0 if remaster() else 480.0 - 51.0

const DICAS := {"loja": "MU Item Shop (X)", "personagem": "Personagem (C)", "inventario": "Inventario (I, V)",
	"amigos": "Amigos (F)", "menu": "Menu (U)"}

var vida := 0
var vida_max := 1
var mana := 0
var mana_max := 1
var sd := 0
var sd_max := 1
var ag := 0
var ag_max := 1
var exp_atual := 0
var exp_antes := 0      # experiencia em que o nivel atual comecou
var exp_prox := 1
var veneno := false   # envenenado: o orbe de vida fica verde (IMAGE_GAUGE_GREEN)
var pagina := 0       # dream: 0 mostra as skills 1 a 5, 1 mostra 6 a 0 (as teclas valem nas duas)
var helper_ligado := false
var pontos := 0       # pontos pra distribuir: o + acende
var reset_pronto := 0 # 0 nada, 1 o reset liberou, 2 o grand reset: o icone do lado da agenda pisca (12/11)
var _icone_agenda: Texture2D = load("res://icones/hud/agenda.png")
var _icone_reset: Texture2D = load("res://icones/hud/reset.png")
var _icone_grand: Texture2D = load("res://icones/hud/grand_reset.png")
var master := false   # classe master no 400: a barra mostra a exp master (Exbar_Master)

# skills (CNewUISkillList): atalhos 1..5 na barra, a atual no quadro verde,
# clique nele abre a lista de todas em cima da barra
var skills: Array = []          # numeros das skills que da pra usar
var atalhos: Array = []         # tecla 1..9,0 -> numero da skill (-1 = vazio)
var skill_atual := -1
var lista_aberta := false
var info_skills := {}
# pocoes (CNewUIItemHotKey): Q W E R -> [item ou {}, quantidade]
var pocoes: Array = [[{}, 0], [{}, 0], [{}, 0], [{}, 0]]
var _extra := 0.0               # quanto a barra sobe quando a lista de skills abre
# Hero->m_pPet: com o Dark Raven vestido as 4 ordens (120 a 123) ficam numa fileira em cima da lista
var comandos_pet := false:
	set(v):
		if v != comandos_pet:
			comandos_pet = v
			_ajustar()

var _tex := {}
var _textos := []    # texto do remaster: sai por ultimo, por cima da moldura, no tamanho de verdade da tela
var _mouse := Vector2(-1, -1)
var _apertado := ""
var _esc := 1.0
var _icones_master := {}   # skill master -> Magic_Icon (dados/master.json)


# arte da dream (arte_dream): chamada no _ready e quando o Option troca
func carregar_arte() -> void:
	for n in ["fundo", "frente"]:
		_tex["dream_" + n] = load(PASTA + arte_dream + "/" + n + ".png")
	queue_redraw()

func _ready() -> void:
	for n in ["menu1", "menu2", "menu3", "orbe_red", "orbe_green", "orbe_blue", "orbe_sd", "orbe_ag", "exbar", "exbar_master", "numeros",
			"bt1", "bt2", "bt3", "bt4", "bt5", "skill1", "skill2", "skill3", "skillbox2", "skillbox_uso", "master_icones"]:
		_tex[n] = textura(n)
	for n in ["fundo", "frente"]:
		_tex["moldura_" + n] = load(PASTA + "remaster/" + n + ".png")
	carregar_arte()
	if FileAccess.file_exists("res://dados/skills.json"):
		info_skills = JSON.parse_string(FileAccess.get_file_as_string("res://dados/skills.json"))
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


# a tela de 640 vira a largura da janela; a barra fica colada embaixo
func _ajustar() -> void:
	var v := get_viewport_rect().size
	_esc = v.x / 640.0
	scale = Vector2(_esc, _esc)
	_extra = (39.0 if skills.size() <= 18 and not comandos_pet else 77.0) if lista_aberta else 0.0
	size = Vector2(640, altura() + _extra)
	position = Vector2(0, v.y - (altura() + _extra) * _esc)
	queue_redraw()


func _topo() -> float:
	return RT if remaster() else TOPO


# ponto da tela de referencia (640x480) -> ponto local deste Control
func _r(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(x, y - _topo(), w, h)


func _rr(r: Rect2) -> Rect2:
	return _r(r.position.x, r.position.y, r.size.x, r.size.y)


# --- onde cada coisa fica (os dois estilos) ---------------------------------------------

func n_atalhos() -> int:
	return 10 if remaster() else 5


func rect_atalho(i: int) -> Rect2:
	if dream():
		var k := i - pagina * 5
		if k < 0 or k > 4:
			return Rect2()
		return _r(212.5 + k * 21.5, 447, 20, 21)
	if remaster():
		return _r(X_SLOTS + i * PASSO_SLOT, Y_SLOTS, SLOT, SLOT)
	return _r(222 + 32 * i, 431, 32, 38)


# a skill atual: clique abre a lista de todas
func rect_atual() -> Rect2:
	if dream():
		return _r(320.5, 446, 21, 23)
	if remaster():
		return _r(X_SLOTS + 10 * PASSO_SLOT + 4, Y_SLOTS, SLOT, SLOT)
	return _r(386, 431, 32, 40)


func rect_pocao(i: int) -> Rect2:
	if dream():
		return _r(343 + i * 22, 447, 20, 21)
	if remaster():
		return _r(16 + (i % 2) * 26, 428 + (i / 2) * 26, 22, 22)
	return _r(10 + i * 38, 443, 20, 20)


func rect_botao(i: int) -> Rect2:
	if dream():
		return [_r(127, 461, 40, 15), _r(473, 461, 40, 15), _r(113.5, 462.5, 12, 12), _r(391, 425, 11, 11), _r(422, 423.5, 14, 14), _r(405, 423.5, 14, 14)][i]
	if remaster():
		return _r(576 + (i % 3) * 21, 430 + (i / 3) * 24, 19, 19)
	return _r(489 + 30 * i, TOPO, 30, 41)


# dream: a aba embaixo da skill atual que troca a pagina (1-5 / 6-0)
func rect_pagina() -> Rect2:
	return _r(320.5, 470, 21, 6.5)


func botoes() -> Array:
	return BOTOES_D if dream() else BOTOES


func rect_exp() -> Rect2:
	if dream():
		return _r(0, 477.3, 640, 2.2)
	return _r(136, 469, 368, 8) if remaster() else _r(2, 470, 629, 10)


# casas das funcoes futuras, na direita da fila de cima da exp
func rect_futura(i: int) -> Rect2:
	return _r(TRILHO.end.x - 2 - (FUTURAS - i) * 19 + 3, Y_FILA + 1, 16, 16)


func _no_orbe(p: Vector2, c: Vector2, raio: float) -> bool:
	return p.distance_to(Vector2(c.x, c.y - _topo())) <= raio


# dentro do losango (|dx|/rx + |dy|/ry <= 1)
func _na_gema(p: Vector2, c: Vector2, folga := 0.0) -> bool:
	var d := p - Vector2(c.x, c.y - _topo())
	return absf(d.x) / (GRX + folga) + absf(d.y) / (GRY + folga) <= 1.0


# so pega o mouse em cima do que esta desenhado (no remaster a faixa tem buraco entre orbe e trilho)
func _has_point(p: Vector2) -> bool:
	if dream():
		p -= Vector2(0, _extra)
		if lista_aberta and p.y < 0:
			return true
		if _na_gema(p, GEMA_V, 3) or _na_gema(p, GEMA_M, 3) or _r(200, 434, 240, 46).has_point(p) or rect_exp().grow(1).has_point(p):
			return true
		for i in BOTOES_D.size():
			if (i != 3 or pontos > 0) and rect_botao(i).grow(1).has_point(p):
				return true
		return false
	if not remaster():
		return Rect2(Vector2.ZERO, size).has_point(p)
	p -= Vector2(0, _extra)
	if lista_aberta and p.y < 0:
		return true
	if _rr(TRILHO).has_point(p) or _no_orbe(p, ORBE_V, RAIO + 6) or _no_orbe(p, ORBE_M, RAIO + 6):
		return true
	# paineis da moldura dos lados (pocoes e botoes); o canto entre o orbe e o trilho fica de fora
	if _r(2, 424, 122, 56).has_point(p) or _r(516, 424, 122, 56).has_point(p):
		return true
	for i in 4:
		if rect_pocao(i).has_point(p):
			return true
	for i in BOTOES.size():
		if rect_botao(i).has_point(p):
			return true
	for i in FUTURAS:
		if rect_futura(i).has_point(p):
			return true
	return false


var _onda := 0.0


# a superficie do liquido balanca: redesenha 20 vezes por segundo
func _process(d: float) -> void:
	_onda += d
	if not remaster() and not dream() and _onda >= 0.1 and recarga.call(skill_atual)[0] > 0.0:
		_onda = 0.0
		queue_redraw()   # a recarga conta no icone
	if (remaster() or dream()) and _onda >= 0.05:
		_onda = 0.0
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, _extra))
	if dream():
		_desenhar_dream()
	elif remaster():
		_desenhar_remaster()
	else:
		_desenhar_classico()
	_desenhar_lista()
	if not _textos.is_empty():
		_soltar_textos()   # os segundos da recarga na barra classica e na lista de skills
	_desenhar_dica()


func _desenhar_classico() -> void:
	draw_texture(_tex.menu1, Vector2(0, 0))
	draw_texture(_tex.menu2, Vector2(256, 0))
	draw_texture(_tex.menu3, Vector2(384, 0))
	_orbe(_tex.orbe_green if veneno else _tex.orbe_red, 158, 432, 45, 39, vida, vida_max)
	_numero(158 + 25, 462, vida)
	_orbe(_tex.orbe_blue, 437, 432, 45, 39, mana, mana_max)
	_numero(437 + 30, 462, mana)
	_orbe(_tex.orbe_sd, 204, 431, 16, 39, sd, sd_max)
	_numero(204 + 15, 462, sd)
	_orbe(_tex.orbe_ag, 420, 431, 16, 39, ag, ag_max)
	_numero(420 + 10, 462, ag)
	# experiencia: 10 partes; a barra mostra quanto da parte atual ja foi
	var r := clampf(float(exp_atual - exp_antes) / maxf(exp_prox - exp_antes, 1), 0.0, 1.0)
	var parte := mini(int(r * 10.0), 9)
	var resto := 1.0 if r >= 1.0 else r * 10.0 - parte
	if resto > 0.0:
		draw_texture_rect(_tex.exbar_master if master else _tex.exbar, _r(2, 473, resto * 629.0, 4), false)
	_numero(635, 469, parte)
	for i in BOTOES.size():
		var q: Rect2 = rect_botao(i)
		var linha := 0
		if _apertado == BOTOES[i] and q.has_point(_mouse):
			linha = 2
		elif q.has_point(_mouse):
			linha = 1
		var t: Texture2D = _tex["bt%d" % [5, 1, 2, 3, 4][i]]
		draw_texture_rect_region(t, q, Rect2(0, 41 * linha, 30, 41))
	# pocoes nas casas Q W E R
	for i in 4:
		if not pocoes[i][0].is_empty():
			ItensMU.desenhar(self, pocoes[i][0], rect_pocao(i))
			_numero(30 + i * 38, 457, pocoes[i][1])
	# atalhos de skill 1..5 e a skill atual
	for i in 5:
		var n: int = atalhos[i] if i < atalhos.size() else -1
		if n < 0 or not usavel(n):
			continue
		var q := rect_atalho(i)
		if n == skill_atual:
			draw_texture_rect(_tex.skillbox_uso, q, false)
		_icone_skill(n, _r(228 + 32 * i, 437, 20, 28))
	if skill_atual >= 0:
		_icone_skill(skill_atual, _r(392, 437, 20, 28))


# --- remaster: tudo desenhado aqui, sem imagem ------------------------------------------

# icones de linha dos 5 botoes, numa caixa de 24 (os mesmos das propostas): linhas e circulos
const GLIFOS := {
	"loja": [[[4, 9], [20, 9], [18, 20], [6, 20], [4, 9]], [[8, 9], [8, 6], [12, 3], [16, 6], [16, 9]]],
	"personagem": [[[4, 21], [6, 16], [12, 13], [18, 16], [20, 21]], ["c", 12, 7, 4]],
	"inventario": [[[4, 8], [20, 8], [19, 20], [5, 20], [4, 8]], [[7, 8], [7, 6], [12, 2], [17, 6], [17, 8]], [[9, 13], [15, 13]]],
	"amigos": [["c", 9, 8, 3.5], ["c", 17, 9, 2.5], [[2, 20], [5, 14], [9, 13], [13, 14], [16, 20]], [[16, 13.5], [20, 15], [22, 19.5]]],
	"menu": [["c", 12, 12, 3], [[12, 2], [12, 5]], [[12, 19], [12, 22]], [[2, 12], [5, 12]], [[19, 12], [22, 12]],
		[[4.9, 4.9], [7, 7]], [[17, 17], [19.1, 19.1]], [[4.9, 19.1], [7, 17]], [[17, 7], [19.1, 4.9]]],
}


func _desenhar_remaster() -> void:
	var f := get_theme_default_font()
	var fc := fonte_forte()
	_textos.clear()
	# moldura (ferramentas/hud/moldura.mjs, 4x): faixa de y 404 a 480 da tela de referencia
	draw_texture_rect(_tex.moldura_fundo, _r(0, 404, 640, 76), false)
	# em cima do trilho: buffs na esquerda (a JanelaBuffs desenha), funcoes futuras na direita
	for i in FUTURAS:
		var q := rect_futura(i)
		_caixa(q, Color(0, 0, 0, 0.6), Color(OURO if q.has_point(_mouse) else OURO2, 0.9), 3.0)
		draw_circle(q.get_center(), 1.3, Color(OURO2, 0.7))
	# exp em 10 partes, e o quanto ja foi no meio da fila
	var r := clampf(float(exp_atual - exp_antes) / maxf(exp_prox - exp_antes, 1), 0.0, 1.0)
	var e := rect_exp()
	if r > 0.0:
		var cor := Color8(120, 170, 255) if master else Color8(242, 212, 140)
		var cheia := Rect2(e.position, Vector2(e.size.x * r, e.size.y))
		_gradiente_h(cheia, Color(cor.darkened(0.55)), cor)
		draw_rect(Rect2(cheia.position, Vector2(cheia.size.x, e.size.y * 0.4)), Color(1, 1, 1, 0.22))
		draw_rect(Rect2(cheia.end.x - 1.0, e.position.y, 1.0, e.size.y), Color(1, 1, 1, 0.7))
	for i in range(1, 10):
		draw_rect(Rect2(e.position.x + e.size.x * i / 10.0 - 0.5, e.position.y, 1, e.size.y), Color(0, 0, 0, 0.85))
	var txt := "%s  %.1f%%" % ["MASTER" if master else "EXP", r * 100.0]
	_texto(fc, Vector2(e.position.x, e.end.y - 1.2), txt, 7, Color8(255, 240, 205), HORIZONTAL_ALIGNMENT_CENTER, e.size.x, true)
	# 10 atalhos de skill (teclas 1..9,0) e a skill atual, que abre a lista
	for i in 10:
		var q := rect_atalho(i)
		var n: int = atalhos[i] if i < atalhos.size() else -1
		var ok: bool = n >= 0 and usavel(n)
		if ok:
			_icone_quadrado(n, q.grow(-1.0))
	var qa := rect_atual()
	if skill_atual >= 0:
		_icone_quadrado(skill_atual, qa.grow(-1.0))
	# orbes: liquido e arco do SD/AG (o vidro e o aro estao na moldura)
	_orbe_vidro(ORBE_V, vida, vida_max, Color8(255, 70, 80) if not veneno else Color8(110, 235, 100),
		Color8(80, 4, 12) if not veneno else Color8(10, 60, 16), sd, sd_max, Color8(255, 200, 61), true, "SD")
	_orbe_vidro(ORBE_M, mana, mana_max, Color8(80, 145, 255), Color8(6, 20, 80), ag, ag_max, Color8(79, 227, 154), false, "AG")
	# pocoes Q W E R
	for i in 4:
		var q := rect_pocao(i)
		if not pocoes[i][0].is_empty():
			ItensMU.desenhar(self, pocoes[i][0], q.grow(-3))
	draw_texture_rect(_tex.moldura_frente, _r(0, 404, 640, 76), false)
	# o que acende por cima da moldura
	for i in 10:
		var q := rect_atalho(i)
		var n: int = atalhos[i] if i < atalhos.size() else -1
		var ativa: bool = n >= 0 and usavel(n) and n == skill_atual
		if ativa:
			_caixa(q.grow(0.5), Color(0, 0, 0, 0), OURO, 3.0)
			_caixa(q.grow(1.8), Color(0, 0, 0, 0), Color(Color8(255, 236, 190), 0.45), 4.0)
		elif q.has_point(_mouse):
			_caixa(q.grow(0.5), Color(1, 1, 1, 0.06), Color(OURO, 0.8), 3.0)
		_texto(fc, q.position + Vector2(1.2, 8.2), str((i + 1) % 10), 7, Color8(255, 226, 150), HORIZONTAL_ALIGNMENT_CENTER, 8.0)
	if qa.has_point(_mouse):
		_caixa(qa.grow(0.5), Color(1, 1, 1, 0.06), Color8(255, 236, 190), 3.0)
	# setinha em cima: abre a lista
	var c := Vector2(qa.get_center().x, qa.position.y - 3.5)
	var s := -1.0 if lista_aberta else 1.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3.5, s * 1.8), c + Vector2(3.5, s * 1.8), c + Vector2(0, -s * 1.8)]), OURO)
	for i in 4:
		var q := rect_pocao(i)
		if q.has_point(_mouse):
			draw_arc(q.get_center(), q.size.x / 2.0 - 0.3, 0, TAU, 32, Color8(255, 236, 190), 1.2, true)
		if not pocoes[i][0].is_empty():
			_texto(f, q.position + Vector2(0, q.size.y + 0.5), str(pocoes[i][1]), 7, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_RIGHT, q.size.x + 3, true)
		_texto(fc, q.position + Vector2(-1.5, 6), "QWER"[i], 7, Color8(255, 210, 120), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	# os 5 botoes, do lado da mana
	for i in BOTOES.size():
		var q := rect_botao(i)
		var cc := q.get_center()
		var sob := q.has_point(_mouse)
		if sob and _apertado == BOTOES[i]:
			draw_circle(cc, q.size.x / 2.0 - 1.5, Color(Color8(90, 70, 30), 0.8))
		if sob:
			draw_arc(cc, q.size.x / 2.0 - 0.3, 0, TAU, 32, Color8(255, 236, 190), 1.2, true)
		_glifo(BOTOES[i], cc, 0.5, OURO if not sob else Color8(255, 240, 200))
	# FPS no canto de baixo a esquerda, em cima da ponta da moldura (verde 50+, amarelo 30+, vermelho abaixo)
	var fps := roundi(Engine.get_frames_per_second())
	_texto(f, _r(6, 419, 0, 0).position, "FPS %d" % fps, 8,
		Color8(150, 230, 120) if fps >= 50 else (Color8(240, 210, 90) if fps >= 30 else Color8(255, 110, 90)))
	_soltar_textos()


# --- dream (06/11): o jeito do MuDream, arte em dados/hud/dream ---------------------------

func _desenhar_dream() -> void:
	var f := get_theme_default_font()
	var fc := fonte_forte()
	var fs := fonte_sans()
	_textos.clear()
	draw_texture_rect(_tex.dream_fundo, _r(0, 404, 640, 76), false)
	# liquido das gemas, por baixo das facetas
	_gema(GEMA_V, vida, vida_max, Color8(255, 86, 70) if not veneno else Color8(120, 235, 100),
		Color8(70, 4, 8) if not veneno else Color8(10, 60, 16))
	_gema(GEMA_M, mana, mana_max, Color8(90, 175, 255), Color8(4, 18, 70))
	# SD (laranja) e AG (roxo) em 4 segmentos
	_barra_segmentos(BARRA_SD, sd, sd_max, Color8(255, 196, 96), Color8(176, 92, 14), false)
	_barra_segmentos(BARRA_AG, ag, ag_max, Color8(222, 120, 255), Color8(110, 30, 160), true)
	# exp: a linha fina de ponta a ponta
	var r := clampf(float(exp_atual - exp_antes) / maxf(exp_prox - exp_antes, 1), 0.0, 1.0)
	var e := rect_exp()
	if r > 0.0:
		var cor := Color8(120, 150, 255) if master else CIANO
		var cheia := Rect2(e.position, Vector2(e.size.x * r, e.size.y))
		_gradiente_h(cheia, cor.darkened(0.5), cor)
		draw_rect(Rect2(cheia.position, Vector2(cheia.size.x, e.size.y * 0.45)), Color(1, 1, 1, 0.25))
	# icones: 5 skills da pagina, a atual, as pocoes
	for i in 10:
		var q := rect_atalho(i)
		var n: int = atalhos[i] if i < atalhos.size() else -1
		if q.size.x > 0.0 and n >= 0 and usavel(n):
			_icone_quadrado(n, q.grow(-1.0))
	var qa := rect_atual()
	if skill_atual >= 0:
		_icone_quadrado(skill_atual, qa.grow(-1.5))
	for i in 4:
		if not pocoes[i][0].is_empty():
			ItensMU.desenhar(self, pocoes[i][0], rect_pocao(i).grow(-2.5))
	draw_texture_rect(_tex.dream_frente, _r(0, 404, 640, 76), false)
	# o que acende por cima: skill escolhida, mouse em cima, teclas embaixo
	for k in 5:
		var i := pagina * 5 + k
		var q := rect_atalho(i)
		var n: int = atalhos[i] if i < atalhos.size() else -1
		if n >= 0 and usavel(n) and n == skill_atual:
			_caixa(q.grow(0.4), Color(0, 0, 0, 0), OURO, 2.0)
		elif q.has_point(_mouse):
			_caixa(q.grow(0.4), Color(1, 1, 1, 0.07), Color(OURO, 0.8), 2.0)
		_texto(fs, Vector2(q.position.x, q.end.y + 6.6), str((i + 1) % 10), 6, Color8(230, 196, 120), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, true)
	if qa.has_point(_mouse):
		_caixa(qa.grow(0.4), Color(1, 1, 1, 0.07), Color8(255, 236, 190), 2.0)
	# aba da pagina embaixo da skill atual
	var rp := rect_pagina()
	_caixa(rp, Color(0, 0, 0, 0.75), Color(OURO if rp.has_point(_mouse) else OURO2, 0.95), 2.0)
	_texto(fs, Vector2(rp.position.x, rp.end.y - 1.1), "1-5" if pagina == 0 else "6-0", 5, Color8(150, 220, 255), HORIZONTAL_ALIGNMENT_CENTER, rp.size.x, true)
	for i in 4:
		var q := rect_pocao(i)
		if q.has_point(_mouse):
			_caixa(q.grow(0.4), Color(1, 1, 1, 0.07), Color(OURO, 0.8), 2.0)
		if not pocoes[i][0].is_empty():
			_texto(fs, Vector2(q.position.x, q.end.y - 1.0), str(pocoes[i][1]), 6, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_RIGHT, q.size.x - 1.0, true)
		_texto(fs, Vector2(q.position.x, q.end.y + 6.6), "QWER"[i], 6, Color8(230, 196, 120), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, true)
	# numeros das gemas e das barras
	for g in [[GEMA_V, vida], [GEMA_M, mana]]:
		var c: Vector2 = g[0]
		_texto(fs, Vector2(c.x - GRX, c.y - _topo() + 3.0), _milhar(g[1]), 8, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, GRX * 2, true)
	_texto(fs, Vector2(BARRA_SD.position.x + 4, BARRA_SD.position.y - _topo() + 3.6), _milhar(sd), 6, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_texto(fs, Vector2(BARRA_AG.position.x, BARRA_AG.position.y - _topo() + 3.6), _milhar(ag), 6, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_RIGHT, BARRA_AG.size.x - 4, true)
	# placas, engrenagem, + e agenda
	for i in 2:
		var q := rect_botao(i)
		var aceso := (i == 0 and helper_ligado) or q.has_point(_mouse)
		if i == 0 and helper_ligado:
			_caixa(q.grow(-1.6), Color(Color8(90, 200, 120), 0.18), Color(0, 0, 0, 0), 2.0)
		_texto(fc, Vector2(q.position.x, q.end.y - 4.4), ["MU HELPER", "LOJA"][i], 6,
			Color8(255, 236, 190) if aceso else Color8(214, 176, 104), HORIZONTAL_ALIGNMENT_CENTER, q.size.x, true)
	var qe := rect_botao(2)
	if qe.has_point(_mouse):
		draw_arc(qe.get_center(), 6.4, 0, TAU, 28, Color8(255, 236, 190), 0.8, true)
	if pontos > 0:
		var qp := rect_botao(3)
		var cp := qp.get_center()
		var brilho := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 220.0)
		var cor := Color8(255, 214, 90).lerp(Color8(255, 250, 220), 0.3 if qp.has_point(_mouse) else 0.0)
		draw_rect(Rect2(cp - Vector2(5, 1.5), Vector2(10, 3)), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(cp - Vector2(1.5, 5), Vector2(3, 10)), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(cp - Vector2(4.4, 0.9), Vector2(8.8, 1.8)), Color(cor, brilho))
		draw_rect(Rect2(cp - Vector2(0.9, 4.4), Vector2(1.8, 8.8)), Color(cor, brilho))
	# agenda e reset: icones de icones/hud (ferramentas/icones/icones_hud.py); o reset pisca quando libera
	var qg := rect_botao(4)
	draw_texture_rect(_icone_agenda, qg.grow(1.0 if qg.has_point(_mouse) else 0.0), false)
	var qr := rect_botao(5)
	var em_cima := qr.has_point(_mouse)
	if reset_pronto > 0:
		var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
		draw_circle(qr.get_center(), qr.size.x * (0.62 + 0.12 * pulso), Color(Color8(255, 214, 90) if reset_pronto == 1 else Color8(200, 150, 255), 0.25 + 0.3 * pulso))
	draw_texture_rect(_icone_grand if reset_pronto == 2 else _icone_reset, qr.grow(1.0 if em_cima else 0.0), false,
		Color.WHITE if reset_pronto > 0 or em_cima else Color(0.75, 0.75, 0.8, 0.8))
	# FPS no canto de baixo a esquerda, em dourado
	var fps := roundi(Engine.get_frames_per_second())
	_texto(fs, _r(4, 474.5, 0, 0).position, "FPS: %d" % fps, 7,
		Color8(255, 210, 90) if fps >= 30 else Color8(255, 110, 90), HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)
	_soltar_textos()


# liquido dentro do losango ate o nivel, mais claro em cima, com a superficie balancando
func _gema(centro: Vector2, v: int, m: int, claro: Color, escuro: Color) -> void:
	var c := Vector2(centro.x, centro.y - _topo())
	var cheio := clampf(float(v) / maxf(m, 1), 0.0, 1.0)
	if cheio <= 0.0:
		return
	var yl := c.y + GRY - 2.0 * GRY * cheio
	var gema := PackedVector2Array([c + Vector2(0, -GRY), c + Vector2(GRX, 0), c + Vector2(0, GRY), c + Vector2(-GRX, 0)])
	var baixo := PackedVector2Array([Vector2(c.x - GRX - 1, yl), Vector2(c.x + GRX + 1, yl), Vector2(c.x + GRX + 1, c.y + GRY + 1), Vector2(c.x - GRX - 1, c.y + GRY + 1)])
	for pol in Geometry2D.intersect_polygons(gema, baixo):
		var cores := PackedColorArray()
		for p in pol:
			cores.append(escuro.lerp(claro, clampf(1.0 - (p.y - (c.y - GRY)) / (2.0 * GRY), 0.0, 1.0) * 0.9 + 0.1))
		draw_polygon(pol, cores)
	draw_circle(c + Vector2(0, GRY * 0.25), GRX * 0.4, Color(claro.lightened(0.35), 0.14))
	if cheio < 0.99:
		var meia := GRX * (1.0 - absf(yl - c.y) / GRY)
		var t := Time.get_ticks_msec() / 1000.0
		var onda := PackedVector2Array()
		for k in 13:
			onda.append(Vector2(lerpf(c.x - meia + 1, c.x + meia - 1, k / 12.0), yl + sin(t * 2.2 + k * 0.9) * 0.45))
		draw_polyline(onda, Color(claro.lightened(0.5), 0.9), 1.0, true)


# barra de 4 segmentos (os sulcos estao no fundo); a AG enche da direita pra esquerda, como a de la
func _barra_segmentos(b: Rect2, v: int, m: int, claro: Color, escuro: Color, da_direita: bool) -> void:
	var q := clampf(float(v) / maxf(m, 1), 0.0, 1.0)
	var w := (b.size.x - 3 * 1.6) / 4.0
	var y := b.position.y - _topo()
	for k in 4:
		var x := b.position.x + k * (w + 1.6)
		var ini := float(3 - k if da_direita else k) / 4.0
		var parte := clampf((q - ini) * 4.0, 0.0, 1.0)
		if parte <= 0.0:
			continue
		var x0 := x + w * (1.0 - parte) if da_direita else x
		var seg := Rect2(x0, y + 0.4, w * parte, b.size.y - 0.8)
		draw_polygon(PackedVector2Array([seg.position, Vector2(seg.end.x, seg.position.y), seg.end, Vector2(seg.position.x, seg.end.y)]),
			PackedColorArray([claro, claro, escuro, escuro]))
		draw_rect(Rect2(seg.position, Vector2(seg.size.x, 0.8)), Color(1, 1, 1, 0.35))


static func _milhar(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "," + s.substr(s.length() - 3) + o
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + o


# orbe de vidro: liquido ate o nivel (o resto fica escuro), brilho, aro dourado e o arco do SD/AG por fora
func _orbe_vidro(centro: Vector2, v: int, m: int, claro: Color, escuro: Color, v2: int, m2: int, cor2: Color, esquerda: bool, nome2: String) -> void:
	var c := Vector2(centro.x, centro.y - _topo())
	var fc := fonte_forte()
	# liquido: pedaco do circulo abaixo da linha do nivel, com a superficie balancando
	var cheio := clampf(float(v) / maxf(m, 1), 0.0, 1.0)
	if cheio > 0.0:
		var s0 := 1.0 - 2.0 * cheio          # seno do angulo da linha (y pra baixo)
		var a0 := asin(clampf(s0, -1.0, 1.0))
		var pts := PackedVector2Array()
		var cores := PackedColorArray()
		var n := 48
		for k in n + 1:
			var ang := lerpf(a0, PI - a0, float(k) / n)
			var p := c + Vector2(cos(ang), sin(ang)) * RAIO
			pts.append(p)
			cores.append(escuro.lerp(claro, clampf(1.0 - (p.y - (c.y - RAIO)) / (2.0 * RAIO), 0.0, 1.0) * 0.85 + 0.15))
		draw_polygon(pts, cores)
		# brilho no meio do liquido e a superficie mais clara
		draw_circle(c + Vector2(0, RAIO * 0.35), RAIO * 0.45, Color(claro.lightened(0.3), 0.12))
		if cheio < 0.99:
			var yl := c.y + s0 * RAIO
			var meia := sqrt(maxf(RAIO * RAIO - (yl - c.y) * (yl - c.y), 0.0))
			var t := Time.get_ticks_msec() / 1000.0
			var onda := PackedVector2Array()
			for k in 17:
				var x := lerpf(c.x - meia + 1, c.x + meia - 1, k / 16.0)
				onda.append(Vector2(x, yl + sin(t * 2.2 + k * 0.8) * 0.5))
			draw_polyline(onda, Color(claro.lightened(0.5), 0.9), 1.2, true)
	# arco do SD (vida, lado de fora esquerdo) ou AG (mana, lado de fora direito): enche de baixo pra cima
	var ra := RAIO + 6.0
	var de := PI * 0.75 if esquerda else PI * 0.25      # embaixo
	var ate := PI * 1.25 if esquerda else -PI * 0.25    # em cima
	draw_arc(c, ra, de, ate, 40, Color(0, 0, 0, 0.85), 4.0, true)
	var q := clampf(float(v2) / maxf(m2, 1), 0.0, 1.0)
	if q > 0.0:
		draw_arc(c, ra, de, lerpf(de, ate, q), 40, cor2, 2.4, true)
		draw_arc(c, ra - 0.6, de, lerpf(de, ate, q), 40, Color(1, 1, 1, 0.35), 0.6, true)
	# numeros
	_texto(fc, c + Vector2(-RAIO, 3), str(v), 12, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, RAIO * 2, true)
	_texto(fc, c + Vector2(-RAIO, 13), "%s %d" % [nome2, v2], 7, cor2.lightened(0.45), HORIZONTAL_ALIGNMENT_CENTER, RAIO * 2, true)


func _caixa(q: Rect2, fundo: Color, borda: Color, raio: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.border_color = borda
	sb.set_border_width_all(1 if borda.a > 0.0 else 0)
	sb.set_corner_radius_all(int(raio))
	sb.anti_aliasing = true
	sb.corner_detail = 4
	draw_style_box(sb, q)


func _gradiente_h(q: Rect2, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]),
		PackedColorArray([a, b, b, a]))


func _texto(f: Font, p: Vector2, s: String, tam: int, cor: Color, alinha := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0, forte := false) -> void:
	_textos.append([f, p, s, tam, cor, alinha, larg, forte])


# a barra e esticada (scale = largura/640): o texto desenhado no tamanho de 640 sairia borrado e serrilhado.
# Aqui ele volta pra escala 1 e sai na fonte do tamanho de verdade da tela.
func _soltar_textos() -> void:
	var k := maxf(_esc, 0.01)
	for t in _textos:
		var tam := maxi(roundi(t[3] * k), 1)
		var larg: float = t[6] * k if t[6] > 0.0 else -1.0
		draw_set_transform(t[1] + Vector2(0, _extra), 0.0, Vector2(1.0 / k, 1.0 / k))
		draw_string_outline(t[0], Vector2.ZERO, t[2], t[5], larg, tam, roundi((3.0 if t[7] else 2.0) * k), Color(0, 0, 0, 0.92))
		draw_string(t[0], Vector2.ZERO, t[2], t[5], larg, tam, t[4])
	# volta pro deslocamento do _draw (a barra desce _extra quando a lista de skills abre); com ZERO aqui a lista e
	# a dica saiam _extra acima de onde o clique e medido (08/11/2026, print do Murilo)
	draw_set_transform(Vector2(0, _extra), 0.0, Vector2.ONE)
	_textos.clear()


# dream: os numeros e as teclas na letra do jogo, engrossada (a HUD de la usa uma sem serifa em negrito)
var _sans: FontVariation


func fonte_sans() -> Font:
	if _sans == null:
		_sans = FontVariation.new()
		_sans.base_font = get_theme_default_font()
		_sans.variation_embolden = 0.7
	return _sans


# fonte de titulo do tema (Spectral SC SemiBold no padrao): numeros dos orbes, exp, teclas e titulos de destaque
static func fonte_forte() -> Font:
	return fonte_tema(0)


# icone da skill no quadrado (a celula e 20x28: mostra o meio)
func _icone_quadrado(n: int, q: Rect2) -> void:
	var ic := icone_skill(n)
	if ic.is_empty() or ic[0] == null:
		return
	var reg: Rect2 = ic[1]
	var lado := minf(reg.size.x, reg.size.y)
	draw_texture_rect_region(ic[0], q, Rect2(reg.position + (reg.size - Vector2(lado, lado)) / 2.0, Vector2(lado, lado)))
	_recarga_sobre(n, q)


func _glifo(nome: String, c: Vector2, esc: float, cor: Color) -> void:
	for g in GLIFOS[nome]:
		if g[0] is String:
			draw_arc(c + (Vector2(g[1], g[2]) - Vector2(12, 12)) * esc, g[3] * esc, 0, TAU, 20, cor, 1.0, true)
		else:
			var pts := PackedVector2Array()
			for p in g:
				pts.append(c + (Vector2(p[0], p[1]) - Vector2(12, 12)) * esc)
			draw_polyline(pts, cor, 1.0, true)


func _desenhar_lista() -> void:
	if lista_aberta:
		for i in skills.size():
			var q := _caixa_lista(i)
			draw_texture_rect(_tex.skillbox_uso if skills[i] == skill_atual else _tex.skillbox2, q, false)
			_icone_skill(skills[i], Rect2(q.position + Vector2(6, 6), Vector2(20, 28)))
			var k := atalhos.find(skills[i])
			if k >= 0:
				_numero(q.position.x + 26, q.position.y + TOPO + 26, (k + 1) % 10)
		# RenderPetSkill: x 353, y 352
		if comandos_pet:
			for i in Pets.COMANDOS:
				var q := _caixa_pet(i)
				draw_texture_rect(_tex.skillbox_uso if Pets.COMANDO + i == skill_atual else _tex.skillbox2, q, false)
				_icone_skill(Pets.COMANDO + i, Rect2(q.position + Vector2(6, 6), Vector2(20, 28)))
				var k := atalhos.find(Pets.COMANDO + i)
				if k >= 0:
					_numero(q.position.x + 26, q.position.y + TOPO + 26, (k + 1) % 10)


# dica em cima da barra (RenderTipText, y 418)
func _desenhar_dica() -> void:
	var d := dica()
	if d != "":
		var f := get_theme_default_font()
		var tam := f.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
		var x := clampf(_mouse.x - tam.x / 2.0, 2.0, 638.0 - tam.x)
		var dy := (RT - 4.0 if remaster() else 418.0) - _topo() - (_extra if lista_aberta else 0.0)
		draw_rect(Rect2(x - 3, dy - 10, tam.x + 6, 13), Color(0, 0, 0, 0.75))
		draw_string(f, Vector2(x, dy), d, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1))


# orbe que enche de baixo pra cima (RenderLifeMana): a parte vazia some por cima
func _orbe(t: Texture2D, x: float, y: float, w: float, h: float, v: int, m: int) -> void:
	var falta := clampf(float(m - v) / maxf(m, 1), 0.0, 1.0)
	if falta >= 1.0:
		return
	draw_texture_rect_region(t, _r(x, y + falta * h, w, h - falta * h), Rect2(0, falta * h, w, h - falta * h))


# RenderNumber: digitos de 12x14 na tira newui_number1, centrados em x, passo 80%
func _numero(x: float, y: float, n: int) -> void:
	var s := str(maxi(n, 0))
	var w := 12.0 * 0.7
	var h := 16.0 * 0.7
	x -= w * s.length() / 2.0
	for c in s:
		var d := c.unicode_at(0) - 48
		draw_texture_rect_region(_tex.numeros, _r(x, y, w, h), Rect2(d * 12, 0, 12, 14))
		x += w * 0.8


# lista de skills: a mesma arrumacao do cliente (alterna direita e esquerda de x 385)
func _caixa_lista(i: int) -> Rect2:
	var x := 385.0
	var y := 390.0 - (TOPO - _topo()) - (24.0 if remaster() else 0.0) - (38.0 if i >= 18 else 0.0)
	if i < 14:
		x = 385.0 + (i / 2) * 32 if i % 2 == 0 else 385.0 - (i / 2 + 1) * 32
	elif i < 18:
		x = 385.0 - 8 * 32 - (i - 14) * 32
	else:
		x = 385.0 - 12 * 32 + (i - 17) * 32
	return _r(x, y, 32, 38)


func _caixa_pet(i: int) -> Rect2:
	return _r(353.0 + 32.0 * i, 352.0 - (TOPO - _topo()) - (24.0 if remaster() else 0.0), 32, 38)


# da pra usar agora: aprendida, ou ordem do corvo com o corvo vestido
func usavel(n: int) -> bool:
	return n in skills or (Pets.e_comando(n) and comandos_pet)


# folha da HUD; as de icone de skill tem versao 4x com rework em dados/hud/hd (ferramentas/icones/aplicar_rework.sh).
# A HD fica com o tamanho da original (size_override): o recorte em pixels da original continua valendo.
# fonte do tema (0 titulo, 2 corpo), com o peso da variavel quando tem
static func fonte_tema(i: int) -> Font:
	var k := "%d_%d" % [tema, i]
	if not _fontes_tema.has(k):
		var fv := FontVariation.new()
		fv.base_font = load("res://fontes/" + FONTES_TEMA[tema][i])
		if FONTES_TEMA[tema][i + 1] > 0:
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): FONTES_TEMA[tema][i + 1]}
		# algarismos alinhados quando a fonte tem (o IM Fell so tem os de estilo antigo)
		fv.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
		_fontes_tema[k] = fv
	return _fontes_tema[k]


# titulo das janelas de peca (Inventario, nome no C): no tema proposto sai na fonte de titulo do tema
static func fonte_titulo(f: Font) -> Font:
	return fonte_tema(0) if tema > 0 else f


static func cor_titulo(c: Color) -> Color:
	return TemaJoia.TITULO if tema > 0 else c


# caminho da peca nova: a do tema proposto se existir, senao a azul de janela/
static func _janela(rel: String) -> String:
	if tema > 0 and ResourceLoader.exists(PASTA + "tema%d/" % tema + rel):
		return PASTA + "tema%d/" % tema + rel
	return PASTA + "janela/" + rel


static func textura(n: String) -> Texture2D:
	if dream() and ResourceLoader.exists(_janela(n + ".png")):
		return peca(PASTA + n + ".png")
	var t: Texture2D = load(PASTA + n + ".png")
	var hd := PASTA + "hd/" + n + ".png"
	if not ResourceLoader.exists(hd):
		return t
	var img_hd := (load(hd) as Texture2D).get_image()
	img_hd.generate_mipmaps()
	var it := ImageTexture.create_from_image(img_hd)
	it.set_size_override(t.get_size())
	return it


# peca de janela do S6 (inv_fundo, inv_topo, btn_vazio, msg_ok...): na HUD dream, se existir a versao 4x em
# dados/hud/janela (ferramentas/hud/janela_dream.mjs), ela entra com o tamanho da original, entao todo recorte e
# toda conta das janelas continuam iguais. Fora de dados/hud direto (subpastas, outros dados) volta o load normal.
static var _pecas := {}


# peca azul que nao troca nenhuma do S6 (jm_moldura, jm_placa, jm_x): o PNG 4x com o tamanho de tela (1/4)
static func peca_nova(n: String) -> Texture2D:
	var caminho := _janela(n + ".png")
	if _pecas.has(caminho):
		return _pecas[caminho]
	var img := (load(caminho) as Texture2D).get_image()
	var tam := img.get_size() / 4
	img.generate_mipmaps()
	var it := ImageTexture.create_from_image(img)
	it.set_size_override(tam)
	_pecas[caminho] = it
	return it


static func peca(caminho: String) -> Texture2D:
	# as pastas da arte de evento (templo/, castelo/, loja/...) tem a peca azul em janela/<pasta>/
	if not dream() or not caminho.begins_with(PASTA) or caminho.begins_with(PASTA + "janela/"):
		return load(caminho)
	if _pecas.has(caminho):
		return _pecas[caminho]
	var t: Texture2D = load(caminho)
	var nova := _janela(caminho.substr(PASTA.length()))
	if ResourceLoader.exists(nova):
		# a peca e 4x: com mipmaps (filtro padrao do projeto) ela reduz sem serrilhar o icone
		var img := (load(nova) as Texture2D).get_image()
		img.generate_mipmaps()
		var it := ImageTexture.create_from_image(img)
		it.set_size_override(t.get_size())
		t = it
	_pecas[caminho] = t
	return t


# icone da skill nas folhas newui_skill (20 x 28 cada), como o RenderSkillIcon
const ICONE_ESPECIAL := {232: [2, 7, 2], 238: [2, 3, 8], 234: [2, 9, 2], 235: [2, 0, 8], 236: [2, 1, 8],
	237: [2, 2, 8], 230: [2, 2, 3], 233: [2, 8, 2], 225: [2, 11, 3],
	76: [3, 4, 0]}   # 76 Plasma Storm (Fenrir): newui_command


func _icone_skill(n: int, r: Rect2) -> void:
	var ic := icone_skill(n)
	draw_texture_rect_region(ic[0], r, ic[1])
	_recarga_sobre(n, r)


# recarga propria da skill (jogo.gd RECARGA_PROPRIA): o icone escurece de cima pra baixo e mostra os segundos
var recarga: Callable = func(_n): return [0.0, 0.0]

func _recarga_sobre(n: int, r: Rect2) -> void:
	var rc: Array = recarga.call(n)
	if rc[0] <= 0.0:
		return
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * rc[0])), Color(0, 0, 0, 0.65))
	draw_rect(Rect2(r.position + Vector2(0, r.size.y * rc[0]), Vector2(r.size.x, r.size.y * (1.0 - rc[0]))), Color(0, 0, 0, 0.25))
	_texto(fonte_forte(), Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4), str(ceili(rc[1])), 11, Color(1, 0.85, 0.4),
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, true)


# icone avulso por id (13/11, Meshy: ferramentas/icones/meshy_skills.py): 80x112 com o tamanho de tela 20x28,
# pras skills que nao tem celula nas folhas (Summoner 214-219, Rage Fighter 260-270, Force Wave 66)
static var _avulsos := {}


static func icone_avulso(pasta: String, n: int) -> Texture2D:
	var c := "res://icones/%s/%d.png" % [pasta, n]
	if not _avulsos.has(c):
		var t: Texture2D = null
		if ResourceLoader.exists(c):
			var img := (load(c) as Texture2D).get_image()
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
			t.set_size_override(Vector2i(20, 28))
		_avulsos[c] = t
	return _avulsos[c]


# [textura, regiao] do icone da skill (a janela do MU Helper usa o mesmo)
func icone_skill(n: int) -> Array:
	var av := icone_avulso("skill", n)
	if av != null:
		return [av, Rect2(0, 0, 20, 28)]
	# skill master (300+): folha da arvore (new_Master_Icon) pelo Magic_Icon do skill_eng
	if n >= JanelaMaster.SKILL_MASTER:
		if _icones_master.is_empty():
			var d := ItensMU._json("res://dados/master.json")
			for k in d.get("skills", {}):
				_icones_master[int(k)] = int(d.skills[k][2])
		var ic: int = _icones_master.get(n, 0)
		return [_tex.master_icones, Rect2((ic % 25) * 20, (ic / 25) * 28, 20, 28)]
	var c: Array
	if Pets.e_comando(n):
		c = [3, n - Pets.COMANDO, 0]   # newui_command, um ao lado do outro
	elif ICONE_ESPECIAL.has(n):
		c = ICONE_ESPECIAL[n]
	elif n in [221, 222]:
		c = [2, n - 221 + 8, 3]
	elif n in [223, 224]:
		c = [2, (n - 223 + 6) % 8, 3]
	elif n >= 57:
		c = [2, (n - 57) % 8, (n - 57) / 8]
	else:
		c = [1, (n - 1) % 8, (n - 1) / 8]
	return [_tex["skill%d" % c[0]], Rect2(c[1] * 20, c[2] * 28, 20, 28)]


func nome_skill(n: int) -> String:
	if Pets.e_comando(n):
		return Pets.dica_comando(n)
	var i: Array = info_skills.get(str(n), ["Skill %d" % n, 0, 0, 0, 0, 0])
	var t: String = i[0]
	if i[4] > 0:
		t += "  ·  mana %d" % i[4]
	if i[5] > 0:
		t += "  ·  AG %d" % i[5]
	return t


func _skill_em(p: Vector2) -> int:
	if lista_aberta:
		for i in skills.size():
			if _caixa_lista(i).has_point(p):
				return skills[i]
		if comandos_pet:
			for i in Pets.COMANDOS:
				if _caixa_pet(i).has_point(p):
					return Pets.COMANDO + i
	for i in n_atalhos():
		if i < atalhos.size() and usavel(atalhos[i]) and rect_atalho(i).has_point(p):
			return atalhos[i]
	return -1


func skill_sob_mouse() -> int:
	return _skill_em(_mouse)


func dica() -> String:
	var p := _mouse
	var sk := _skill_em(p)
	if sk >= 0:
		return nome_skill(sk) + ("  (numero no teclado: atalho)" if lista_aberta else "")
	if rect_atual().has_point(p):
		return (nome_skill(skill_atual) + "  ·  " if skill_atual >= 0 else "") + "clique: todas as skills"
	for i in 4:
		if rect_pocao(i).has_point(p) and not pocoes[i][0].is_empty():
			return "%s (%s)" % [ItensMU.nome(pocoes[i][0]), "QWER"[i]]
	if dream():
		if rect_pagina().has_point(p):
			return "Trocar as skills da barra (%s)" % ("6 a 0" if pagina == 0 else "1 a 5")
		if _na_gema(p, GEMA_V):
			return "Vida %d / %d" % [vida, vida_max]
		if _na_gema(p, GEMA_M):
			return "Mana %d / %d" % [mana, mana_max]
		if _rr(BARRA_SD).grow(1.5).has_point(p):
			return "SD %d / %d" % [sd, sd_max]
		if _rr(BARRA_AG).grow(1.5).has_point(p):
			return "AG %d / %d" % [ag, ag_max]
		if rect_exp().grow(1.5).has_point(p):
			var r := clampf(float(exp_atual - exp_antes) / maxf(exp_prox - exp_antes, 1), 0.0, 1.0)
			return "%s %s / %s  (%.1f%%)" % ["Master Exp" if master else "Exp", ItemChao._milhar(exp_atual), ItemChao._milhar(exp_prox), r * 100.0]
		var bd := _botao_em(p)
		if bd == "pontos":
			return "%d pontos pra distribuir (C)" % pontos
		if bd == "reset" and reset_pronto > 0:
			return "%s liberado: clique pra fazer" % ("Grand reset" if reset_pronto == 2 else "Reset")
		return DICAS_D.get(bd, "")
	if remaster():
		if _no_orbe(p, ORBE_V, RAIO):
			return "Vida %d / %d" % [vida, vida_max]
		if _no_orbe(p, ORBE_M, RAIO):
			return "Mana %d / %d" % [mana, mana_max]
		if _no_orbe(p, ORBE_V, RAIO + 6):
			return "SD %d / %d" % [sd, sd_max]
		if _no_orbe(p, ORBE_M, RAIO + 6):
			return "AG %d / %d" % [ag, ag_max]
		if rect_exp().grow(2).has_point(p):
			return "%s %s / %s" % ["Master Exp" if master else "Exp", ItemChao._milhar(exp_atual), ItemChao._milhar(exp_prox)]
		for i in FUTURAS:
			if rect_futura(i).has_point(p):
				return "Em breve"
		return DICAS.get(_botao_em(p), "")
	if _r(158, 432, 45, 39).has_point(p):
		return "Vida %d / %d" % [vida, vida_max]
	if _r(437, 432, 45, 39).has_point(p):
		return "Mana %d / %d" % [mana, mana_max]
	if _r(204, 431, 16, 39).has_point(p):
		return "SD %d / %d" % [sd, sd_max]
	if _r(420, 431, 16, 39).has_point(p):
		return "AG %d / %d" % [ag, ag_max]
	if _r(2, 470, 629, 10).has_point(p):
		return "%s %s / %s" % ["Master Exp" if master else "Exp", ItemChao._milhar(exp_atual), ItemChao._milhar(exp_prox)]
	var b := _botao_em(p)
	return DICAS.get(b, "")


func _botao_em(p: Vector2) -> String:
	var l := botoes()
	for i in l.size():
		if rect_botao(i).has_point(p):
			if dream() and l[i] == "pontos" and pontos <= 0:
				continue
			return l[i]
	return ""


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mouse = ev.position - Vector2(0, _extra)
		queue_redraw()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
		_mouse = ev.position - Vector2(0, _extra)
		for i in 4:
			if rect_pocao(i).has_point(_mouse):
				usar_atalho.emit(i)
		accept_event()
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_mouse = ev.position - Vector2(0, _extra)
		if ev.pressed:
			var sk := _skill_em(_mouse)
			if sk >= 0:
				escolheu_skill.emit(sk)
				if lista_aberta:
					lista_aberta = false
					_ajustar()
				accept_event()
				return
			if dream() and rect_pagina().has_point(_mouse):
				pagina = 1 - pagina
				queue_redraw()
				accept_event()
				return
			if rect_atual().has_point(_mouse):
				lista_aberta = not lista_aberta
				_ajustar()
				accept_event()
				return
		if ev.pressed:
			_apertado = _botao_em(_mouse)
		else:
			var b := _botao_em(_mouse)
			if b != "" and b == _apertado:
				botao.emit(b)
			_apertado = ""
		queue_redraw()
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse = Vector2(-1, -1)
		_apertado = ""
		queue_redraw()


func atualizar() -> void:
	queue_redraw()


func fechar_lista() -> void:
	if lista_aberta:
		lista_aberta = false
		_ajustar()
