class_name TextosMU
extends Control
# Textos do mundo no jeito do cliente S6, desenhados em 2D por cima do 3D:
# - nome em cima da cabeca (Chat.cpp RenderBoolean): fonte normal (11 px em 480 de altura,
#   16 px de 1080 pra cima), caixa justa no texto, base da caixa 60 acima do topo do corpo;
# - nome do item no chao (ZzzInventory, BuildGroundItemLabelDescriptor): fundo preto, cor pelo
#   tipo do item; com o mouse em cima sai no mouse, e o Alt liga e desliga o de todos;
# - numero do dano: era o ZzzEffectPoint (digitos de 16 px do FontTest esticados, um por cima do outro e 3 copias
#   no critico); desde 08/11 (pedido do Murilo: serrilhado e embolado) sai na letra do jogo em negrito (MSDF, nitida
#   em qualquer tamanho) com contorno, um numero por golpe, e cada golpe novo no mesmo alvo sai ao lado e mais alto;
# - barra de vida do monstro (08/11): em cima da cabeca, nao mais no alto da tela; aparece com o mouse em cima, no
#   alvo e por 4 s depois de levar dano, com um rastro claro que desce atras da vida.

const NEGRITO := preload("res://fontes/negrito.tres")
const AMARELO := Color(1.0, 0.8, 0.1)
# cor do nome pelo estado de heroi (SetPlayerColor): 0 novo, 1 heroi, 2 heroi menor, 3 comum, 4 aviso de PK, 5 e 6 PK
const CORES_HEROI := [Color8(150, 255, 240), Color8(100, 120, 255), Color8(140, 180, 255), Color8(200, 220, 255),
	Color8(255, 150, 60), Color8(255, 80, 30), Color8(255, 0, 0)]
const MARCA_GENS := [null, preload("res://dados/hud/gens_marca_d.png"), preload("res://dados/hud/gens_marca_v.png")]
const PLACA := preload("res://dados/hud/castelo/marca_lado.png")   # FormationMark: 3 x 3 quadros de 84 px
const JOIAS := ["14,13", "14,14", "14,16", "14,22", "14,31", "14,41", "14,42", "14,43", "14,44", "12,15", "12,30", "12,31", "14,151", "14,152", "14,153", "14,156", "14,157"]

static var atual: TextosMU
var jogo: Node
var nomes_itens := true      # Alt liga e desliga o nome de todos os itens do chao
var _pontos: Array[Dictionary] = []
var _topo_nome := {}         # id -> y do alto da pilha do nome nesta pintura (a placa do castelo vai em cima)
var _rastro := {}            # id do monstro -> parte da barra que o rastro claro ainda mostra


func _ready() -> void:
	atual = self
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# numero do dano (ou Miss com dano 0) saindo da cabeca do alvo. tam: altura da letra em pixels de uma tela de 720;
# forte: golpe especial (critico, excelente, duplo), entra maior e encolhe; rotulo: palavra pequena em cima
# ("DUPLO", "COMBO"). Golpes seguidos no mesmo alvo empilham: o novo sai embaixo e empurra os de antes pra cima
# (_empilhar), com um leve vai e vem pros lados.
var _lado := 1.0


func ponto(alvo: Node3D, dano: int, cor: Color, tam := 22.0, forte := false, rotulo := "") -> void:
	_lado = -_lado
	_pontos.append({alvo = alvo, pos = alvo.global_position, t = 0.0, dur = 1.25 if forte else 1.0, tam = tam,
		forte = forte, cor = cor, texto = _milhar(dano) if dano > 0 else "MISS", rotulo = rotulo,
		dx = _lado * randf_range(4.0, 14.0), dy = 0.0})


# subida natural de cada numero (pixels da tela de 720, pra cima negativo) e a pilha por alvo: do mais novo pro
# mais velho, cada um fica pelo menos uma linha acima do de baixo
func _empilhar() -> void:
	var grupos := {}
	for p in _pontos:
		grupos.get_or_add(p.alvo, []).append(p)
	for lista: Array in grupos.values():
		lista.sort_custom(func(a, b): return a.t < b.t)
		var teto := INF
		for p in lista:
			var natural := -(1.0 - pow(1.0 - minf(p.t / 0.8, 1.0), 3.0)) * 46.0
			# centro do numero: meia letra abaixo do teto; a palavra (DUPLO, COMBO) ocupa mais meia letra em cima
			p.dy = minf(natural, teto - p.tam * 0.5 - 2.0)
			teto = p.dy - p.tam * (1.05 if p.rotulo != "" else 0.5)


static func _milhar(n: int) -> String:
	var t := str(n)
	var r := ""
	while t.length() > 3:
		r = "," + t.substr(t.length() - 3) + r
		t = t.substr(0, t.length() - 3)
	return t + r


func _process(dt: float) -> void:
	for p in _pontos.duplicate():
		if is_instance_valid(p.alvo):
			p.pos = (p.alvo as Node3D).global_position
		p.t += dt
		if p.t >= p.dur:
			_pontos.erase(p)
	for id in _rastro.keys():
		if not jogo or not jogo.entidades.has(id):
			_rastro.erase(id)
	queue_redraw()


# fonte normal do cliente: 11 px em 480 de altura ate 16 px em 1080, em unidades do canvas
func _fonte() -> Array:
	var janela := float(DisplayServer.window_get_size().y)
	var k := janela / get_viewport_rect().size.y          # pixels de verdade por unidade do canvas
	var px := 11.0 + 5.0 * clampf((janela / 480.0 - 1.0) / 1.25, 0.0, 1.0)
	return [maxi(int(round(px / k)), 8), k]


func _draw() -> void:
	if jogo == null or jogo.eu == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var f := get_theme_default_font()
	var fk := _fonte()
	var tam: int = fk[0]
	var sob = jogo.item_sob
	for it: ItemChao in jogo.itens.values():
		if is_instance_valid(it) and (nomes_itens or it == sob):
			var p := it.global_position + Vector3.UP * 0.3
			if cam.is_position_behind(p):
				continue
			var s := cam.unproject_position(p) - Vector2(0, 15.0 * get_viewport_rect().size.y / 480.0)
			if it == sob and not nomes_itens:
				s = get_local_mouse_position() - Vector2(0, 15.0 * get_viewport_rect().size.y / 480.0)
			_caixa(f, tam, it.nome, s, _cor_item(it.dados), Color.BLACK, _joia(it.dados), true)
	_topo_nome.clear()
	for e: Entidade in jogo.entidades.values():
		if is_instance_valid(e) and not e.morto and e.tipo == "monstro":
			_vida(cam, e)
	for e: Entidade in jogo.entidades.values():
		if is_instance_valid(e) and not e.morto and e.nome_visivel():
			_nome(cam, f, tam, e)
	for e: Entidade in jogo.entidades.values():
		if is_instance_valid(e) and not e.morto and e.placa >= 0:
			_placa(cam, e)
	for e: Entidade in jogo.entidades.values():
		if is_instance_valid(e) and not e.morto and e.has_meta("pedra_estagio") and int(e.get_meta("pedra_estagio")) < 5:
			_barra_obra(cam, e, int(e.get_meta("pedra_estagio")))
	_empilhar()
	for p in _pontos:
		_numero(cam, p)


# placa do lado na batalha do castelo (CSParts2D + RenderSprite com BITMAP_FORMATION_MARK, rodada 26): um terco da
# textura em cada lado (u e v de 0,33), 64 x 64 (0,64) na altura do osso 20 + 120, com o tamanho que teria
# la no 3D (encolhe longe da camera)
func _placa(cam: Camera3D, e: Entidade) -> void:
	var p := e.global_position + Vector3.UP * (e.altura() + 1.0)
	if cam.is_position_behind(p):
		return
	var s := cam.unproject_position(p)
	var lado := s.distance_to(cam.unproject_position(p + cam.global_basis.x * 0.64))
	# com o nome a mostra, a placa sobe pra cima da caixa do nome (e da guilda) em vez de ficar atras dela
	if _topo_nome.has(e.id):
		s.y = minf(s.y, _topo_nome[e.id] - lado / 2.0 - 2.0)
	var q := e.placa
	draw_texture_rect_region(PLACA, Rect2(s - Vector2(lado, lado) / 2.0, Vector2(lado, lado)),
		Rect2((q % 3) * 84.48, (q / 3) * 84.48, 84.48, 84.48))


# RenderBuildTimes (GMBattleCastle): a Life Stone subindo (C1 B9 01, estagio 0 a 4) tem a barra de 50x2 em cima,
# 100 acima da caixa do modelo, cheia em estagio / 5 (RenderBar: sombra 80000000, moldura 003333, trilho 003232, verde 00C832)
func _barra_obra(cam: Camera3D, e: Entidade, estagio: int) -> void:
	var alto: float = (e.boneco.altura if e.boneco else 1.5) + 1.0
	var p := e.global_position + Vector3.UP * alto
	if cam.is_position_behind(p):
		return
	var k := get_viewport_rect().size.y / 480.0
	var s := cam.unproject_position(p)
	var x := s.x - 25 * k
	var y := s.y + 12 * k
	draw_rect(Rect2(x + k, y + k, 54 * k, 6 * k), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(x, y, 54 * k, 6 * k), Color8(0, 0x33, 0x33))
	draw_rect(Rect2(x + 2 * k, y + 2 * k, 50 * k, 2 * k), Color8(0, 0x32, 0x32))
	draw_rect(Rect2(x + 2 * k, y + 2 * k, 50 * k * estagio / 5.0, 2 * k), Color8(0, 0xC8, 0x32))


# barra de vida em cima da cabeca do monstro (08/11; antes era o foco no alto da tela). O 1.04d nao recebe a vida do
# monstro: sai da vida maxima do banco menos o dano que este cliente viu ele levar. Com o mouse em cima (ou no alvo),
# o nome com o nivel vai logo acima dela (_nome).
func _barra_na_cabeca(e: Entidade) -> bool:
	if jogo.barra_boss and jogo.barra_boss.visible and int(jogo.barra_boss.dados.get("id", -1)) == e.id:
		return false   # o boss tem a barra do topo (BarraBoss)
	if int(jogo.monstros_vida.get(str(e.numero), [0, 0])[1]) <= 0:
		return false
	return true   # 16/11 (Murilo): todo monstro vivo tem a barra sempre na cabeca, nao so depois do dano


func _ponto_cabeca(cam: Camera3D, e: Entidade) -> Vector2:
	var p := e.global_position + Vector3.UP * (e.altura() + 0.35)
	return Vector2(INF, INF) if cam.is_position_behind(p) else cam.unproject_position(p)


func _vida(cam: Camera3D, e: Entidade) -> void:
	if not _barra_na_cabeca(e):
		return
	var s := _ponto_cabeca(cam, e)
	if s.x == INF:
		return
	var info: Array = jogo.monstros_vida.get(str(e.numero), [0, 0])
	var resto := clampf(1.0 - float(e.dano_visto) / info[1], 0.0, 1.0)
	var rastro: float = _rastro.get(e.id, resto)
	rastro = maxf(resto, rastro - get_process_delta_time() * 0.6)
	_rastro[e.id] = rastro
	var k := get_viewport_rect().size.y / 720.0
	var b := Rect2(round(s.x - 34 * k), round(s.y - 7 * k), round(68 * k), maxf(round(7 * k), 4.0))
	var a := 1.0
	draw_rect(b.grow(1.0), Color(0, 0, 0, 0.75 * a))
	draw_rect(b, Color(0.16, 0.03, 0.03, 0.9 * a))
	var dentro := b.grow(-1.0)
	if rastro > resto:
		draw_rect(Rect2(dentro.position.x + dentro.size.x * resto, dentro.position.y, dentro.size.x * (rastro - resto), dentro.size.y), Color(1, 0.85, 0.6, 0.85 * a))
	if resto > 0.0:
		var cheio := Rect2(dentro.position, Vector2(dentro.size.x * resto, dentro.size.y))
		draw_rect(cheio, Color(0.78, 0.07, 0.05, a))
		draw_rect(Rect2(cheio.position, Vector2(cheio.size.x, ceilf(cheio.size.y * 0.4))), Color(1, 0.38, 0.3, 0.55 * a))
	_topo_nome[e.id] = b.position.y - 2.0


func _nome(cam: Camera3D, f: Font, tam: int, e: Entidade) -> void:
	if jogo.barra_boss and jogo.barra_boss.visible and int(jogo.barra_boss.dados.get("id", -1)) == e.id and not e.falando():
		return   # o boss com a barra do topo: o nome ja esta la (e a cabeca de 9 m bateria na barra)
	var p := e.global_position + Vector3.UP * (e.altura() + 0.6)
	if cam.is_position_behind(p):
		return
	var s := cam.unproject_position(p)
	var rotulo := e.nome
	if e.tipo == "monstro":
		var nv: int = int(jogo.monstros_vida.get(str(e.numero), [0, 0])[0])
		if nv > 0:
			rotulo = "%s  Lv %d" % [e.nome, nv]
		if _topo_nome.has(e.id):   # a barra de vida esta na cabeca: o nome vai logo acima dela
			s.y = minf(s.y, _topo_nome[e.id])
	# balao de fala (CHATBOX): as linhas logo acima da cabeca, fundo azul escuro, e o nome sobe em cima delas;
	# nos ultimos 0,4 s vai sumindo
	if e.falando():
		var h := f.get_height(tam)
		var a := clampf((e.fala_ate - Time.get_ticks_msec()) / 400.0, 0.5, 1.0)
		for i in range(e.fala.size() - 1, -1, -1):
			_caixa(f, tam, e.fala[i], s, Color8(230, 220, 200, int(255 * a)), Color8(10, 30, 50, int(150 * a)), false, false)
			s.y -= h
		s.y -= 2
	if e.icone_npc() != "":
		_nome_npc(f, tam, e, s)
		return
	var cor: Color = CORES_HEROI[clampi(e.heroi, 0, 6)]
	var fundo := Color8(10, 30, 50, 150)
	match e.tipo:
		"eu":
			fundo = Color8(60, 100, 0, 150)
		"npc", "guarda":
			cor = Color8(150, 255, 240)
		"monstro":
			cor = Color8(255, 230, 200)
			fundo = Color8(100, 0, 0, 255)
	if not jogo.guerra.is_empty() and e.tipo in ["eu", "jogador"]:
		if jogo.inimigo_da_guerra(e):
			fundo = Color8(50, 0, 0, 150)
		elif e.guilda >= 0 and e.guilda == jogo.minha_guilda:
			fundo = Color8(30, 50, 0, 150)
	# Gens (Chat.cpp): a marca do titulo (40x55, 0,8 da folha) colada a esquerda do nome; em Vulcanus quem e do
	# outro Gens e ja tem contribuicao aparece so com a marca, sem o nome
	if e.tipo in ["eu", "jogador"] and (e.gens == 1 or e.gens == 2) and (jogo.eu_skin if e.tipo == "eu" else e.skin) == 0:
		var k := get_viewport_rect().size.x / 640.0
		var h := f.get_height(tam)
		if jogo.inimigo_gens(e) and e.gens != jogo.minha_gens and e.gens_contribuicao > 0:
			_marca_gens(Rect2(s.x - 19 * k, s.y - h / 2.0 - 27.5 * k, 40 * k, 55 * k), e)
			return
		var w := f.get_string_size(e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 3.0
		_marca_gens(Rect2(round(s.x - w / 2.0) - 40 * k + 1, s.y - h / 2.0 - 27.5 * k, 40 * k, 55 * k), e)
	_caixa(f, tam, rotulo, s, cor, fundo, false, false)
	# RenderPartyHP: membro do grupo (menos eu) com a barra de 42x5 em cima do nome, 10 pedacos de 3x2
	if e.tipo == "jogador" and jogo.janela_grupo:
		var passo: int = jogo.janela_grupo.passo_de(e.nome)
		if passo >= 0:
			var k := get_viewport_rect().size.y / 480.0
			var b := Rect2(round(s.x - 21 * k), round(s.y - f.get_height(tam) - 7 * k), round(42 * k), round(5 * k))
			draw_rect(b, Color8(0, 0, 0, 255))
			draw_rect(b.grow(-k * 0.5), Color8(0x33, 0, 0, 255))
			for i in passo:
				draw_rect(Rect2(b.position.x + (2 + 4 * i) * k, b.position.y + 1.5 * k, 3 * k, 2 * k), Color8(250, 10, 0))
	var y := f.get_height(tam) + 2
	# guilda: "[Nome] Master" em cima do nome e "<Alianca> Alliance master" em cima dela (AddGuildName); verde pra mim
	# e pra minha guilda, vermelho pro rival e a alianca dele, azul claro pros outros
	if e.guilda >= 0 and e.tipo in ["eu", "jogador"] and Guildas.info.has(e.guilda):
		var g := "[%s]" % Guildas.nome(e.guilda)
		var c := Guildas.cargo(e.guilda_cargo) if e.guilda_cargo != 0 else DicaItem.t(1330)
		if e.guilda_cargo != 255:
			g += " " + c
		var cor_g := Color8(230, 230, 255)
		var fundo_g := Color8(10, 30, 50, 150)
		var r: int = e.guilda_rel | e.guilda_relacao
		if e.tipo == "eu":
			cor_g = Color8(200, 255, 0)
			fundo_g = Color8(60, 100, 0, 150)
		elif r & 10:
			cor_g = Color8(255, 30, 0)
			fundo_g = Color8(0, 0, 0, 150)
		elif e.guilda == jogo.minha_guilda or r != 0:
			cor_g = Color8(200, 255, 0)
			fundo_g = Color8(20, 50, 80, 150)
		_caixa(f, tam, g, s - Vector2(0, y), cor_g, fundo_g, false, false)
		y += f.get_height(tam) + 2
		var alianca: String = Guildas.info[e.guilda].alianca
		if alianca != "":
			# o original escreve "Alliance" pro GR_UNION e logo apaga (o if seguinte sobrescreve): fica sem sufixo
			var u := "<%s>" % alianca
			var mestre: bool = e.guilda_cargo == 128
			if r & 4:
				u += " " + DicaItem.t(1296 if mestre else 1295)
			elif r & 2:
				u += " " + DicaItem.t(1298 if mestre else 1297)
			elif r & 8:
				u += " " + DicaItem.t(1299)
			_caixa(f, tam, u, s - Vector2(0, y), cor_g, fundo_g, false, false)
			y += f.get_height(tam) + 2
	# loja pessoal aberta: o titulo em cima do nome (PersonalShopTitleImp), mais forte com o mouse
	var titulo: String = jogo.titulos_lojas.get(e.id, "")
	if titulo != "":
		var em_cima: bool = e == jogo.sobre
		_caixa(f, tam, titulo, s - Vector2(0, y), Color8(250, 150, 0) if em_cima else Color8(230, 230, 0),
			Color8(250, 150, 0, 128) if em_cima else Color8(108, 57, 41, 128), false, false)
		y += f.get_height(tam) + 2
	_topo_nome[e.id] = s.y - y


# NPC no jeito da MuDream (12/11): o nome em azul claro com contorno, sem caixa, e o icone do que ele faz em cima,
# boiando devagar; o Zoak mostra o estado da missao do mapa (! pra pegar, V apagado, V aceso pulsando pra entregar)
func _nome_npc(f: Font, tam: int, e: Entidade, s: Vector2) -> void:
	var em_cima: bool = e == jogo.sobre
	var cor := Color8(170, 235, 255) if em_cima else Color8(120, 210, 250)
	var base := Vector2(round(s.x), round(s.y - f.get_descent(tam)))
	var w := f.get_string_size(e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string_outline(NEGRITO, base - Vector2(w / 2.0, 0), e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.85))
	draw_string(NEGRITO, base - Vector2(w / 2.0, 0), e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	var marca := ""
	if jogo.janela_quests_main:
		marca = jogo.janela_quests_main.marca_mapa(jogo.mapa_atual)
	var ic := IconesNpc.icone(e.icone_npc(), marca)
	var tex := IconesNpc.textura(ic)
	var h := f.get_height(tam)
	var k := h / 16.0
	var t := Time.get_ticks_msec() / 1000.0
	var lado := h * 2.4 * (1.0 + (0.08 * sin(t * 4.0) if ic == "quest_pronta" or ic == "quest_nova" else 0.0))
	var topo := s.y - h + 2.0 * k + sin(t * 2.0 + e.id) * 2.0 * k
	if tex:
		draw_texture_rect(tex, Rect2(s.x - lado / 2.0, topo - lado, lado, lado), false)
	_topo_nome[e.id] = topo - lado


# caixa justa no texto (3 px a mais de largura no nome), centrada em x; base em s.y
# (centro) ou base da caixa em s.y (nome de cabeca)
func _caixa(f: Font, tam: int, texto: String, s: Vector2, cor: Color, fundo: Color, negrito: bool, centro_y: bool) -> void:
	var w := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 3.0
	var h := f.get_height(tam)
	var r := Rect2(round(s.x - w / 2.0), round(s.y - (h / 2.0 if centro_y else h)), round(w), round(h))
	draw_rect(r, fundo)
	var base := Vector2(r.position.x + 1.5, r.position.y + f.get_ascent(tam))
	draw_string(f, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	if negrito:
		draw_string(f, base + Vector2(0.6, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _marca_gens(r: Rect2, e: Entidade) -> void:
	draw_texture_rect_region(MARCA_GENS[e.gens], r, JanelaGens.regiao_marca(e.gens_titulo))


static func _joia(d: Dictionary) -> bool:
	return not d.has("zen") and "%d,%d" % [d.grupo, d.numero] in JOIAS


# cor do nome no chao, na ordem do cliente
static func _cor_item(d: Dictionary) -> Color:
	if d.has("zen") or _joia(d):
		return AMARELO
	# excelente e asa com linha de tier: a cor do melhor tier (DicaItem.melhor_tier)
	var tier := DicaItem.melhor_tier(d)
	if tier > 0:
		return DicaItem.COR_TIER[tier]
	var g: int = d.grupo
	var n: int = d.numero
	var asa := g == 12 and (n <= 6 or n >= 36 and n <= 43 or n == 49 or n == 50 or n >= 130 and n <= 135)
	if (int(d.get("exc", 0)) & 63) and not asa:
		return Color(0.1, 1.0, 0.5)
	var nv: int = d.get("nivel", 0)
	if nv >= 7:
		return AMARELO
	if d.get("skill", false) or d.get("sorte", false) or int(d.get("opcao", 0)) > 0:
		return Color(0.4, 0.7, 1.0)
	if nv == 0:
		return Color(0.7, 0.7, 0.7)
	if nv < 3:
		return Color(0.9, 0.9, 0.9)
	if nv < 5:
		return Color(1.0, 0.5, 0.2)
	return Color(0.4, 0.7, 1.0)


# numero do dano: sobe da cabeca com freio, o forte entra 1,6x maior e encolhe em 0,15 s, some no ultimo terco.
# Desenhado em pixels de verdade da janela (draw_set_transform 1/k) pra letra MSDF sair fina e o contorno inteiro.
func _numero(cam: Camera3D, p: Dictionary) -> void:
	var alto := 2.0
	if is_instance_valid(p.alvo) and p.alvo is Entidade:
		alto = (p.alvo as Entidade).altura() + 0.7
	var w: Vector3 = p.pos + Vector3.UP * alto
	if cam.is_position_behind(w):
		return
	var k := float(DisplayServer.window_get_size().y) / get_viewport_rect().size.y   # pixels da janela por unidade
	var px := float(DisplayServer.window_get_size().y) / 720.0                       # escala da tela de 720
	var u: float = p.t / p.dur
	var c := cam.unproject_position(w) * k + Vector2(p.dx * px, p.dy * px)
	var esc := 1.0
	if p.forte:
		esc = lerpf(1.6, 1.0, minf(p.t / 0.15, 1.0))
	var a := clampf((1.0 - u) / 0.35, 0.0, 1.0)
	var tam := int(round(p.tam * px * esc))
	var f: Font = NEGRITO
	var cor: Color = p.cor
	cor.a = a
	var largura := f.get_string_size(p.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := Vector2(c.x - largura / 2.0, c.y + tam * 0.35)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0 / k, 1.0 / k))
	var contorno := maxi(int(round(tam * 0.16)), 3)
	draw_string_outline(f, base, p.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, contorno, Color(0, 0, 0, 0.85 * a))
	draw_string(f, base, p.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
	if p.rotulo != "":
		var tr := int(round(tam * 0.45))
		var lr := f.get_string_size(p.rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tr).x
		var br := Vector2(c.x - lr / 2.0, base.y - tam * 0.95)
		draw_string_outline(f, br, p.rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tr, maxi(contorno - 1, 2), Color(0, 0, 0, 0.85 * a))
		draw_string(f, br, p.rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tr, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
