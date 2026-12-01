class_name TemaJoia
extends RefCounted
# Tema 3 "Joia" (escolhido pelo Murilo em 03/11, baixar/botoes): vidro escuro arredondado com aro dourado e brilho
# em cima, como os orbes e as pocoes do HUD remaster. Principal = joia dourada, perigo = joia vermelha.
# Tudo em StyleBoxFlat (sem imagem), em unidades da tela de 640x480 (quem chama ja esta escalado).

# 09/11 (pedido do Murilo: "essa hud azul, deixe como padrao... ja replicar em todas"): na HUD dream a mesma
# paleta vira o AZUL das pecas de ferramentas/hud/janela_dream.mjs (FUNDO1/FUNDO2, AZUL, AZUL_BORDA). Os nomes
# OURO* ficam (sao o "acento" do tema); quem desenha janela, botao, campo, aba ou marcar usa daqui e sai azul.
# Paleta escolhida por paleta(), chamada pelo jogo.gd logo depois de HudMu.estilo.
static var OURO := Color8(217, 180, 106)
static var OURO2 := Color8(138, 106, 46)
static var OURO3 := Color8(242, 212, 140)
static var TEXTO := Color8(243, 234, 216)
static var APAGADO := Color8(143, 134, 118)
static var VIDRO := Color8(20, 20, 24, 242)
static var FUNDO_CAMPO := Color8(8, 8, 10)
static var TITULO := Color8(217, 180, 106)   # letra do titulo das janelas
static var RAIO_MAX := 999.0                 # azul: cantos quase retos, como as pecas
static var TRILHO := Color8(44, 39, 30)      # trilho da barra de rolar
static var azul := false


static func paleta(dream: bool) -> void:
	azul = dream
	if dream:
		OURO = Color8(120, 191, 255)      # AZUL_BORDA
		OURO2 = Color8(58, 84, 120)       # ferro azulado da moldura
		OURO3 = Color8(170, 214, 255)
		TEXTO = Color8(232, 236, 244)
		APAGADO = Color8(120, 134, 156)
		VIDRO = Color8(21, 32, 49, 245)   # FUNDO1 #152031
		FUNDO_CAMPO = Color8(6, 9, 15)
		TITULO = Color8(244, 226, 170)    # creme da placa do titulo (Inventario)
		RAIO_MAX = 3.0
		TRILHO = Color8(34, 48, 70)
		# 14/11: o padrao da dream e o Tema 3 Obsidiana e prata (HudMu.tema 3); o azul acima so com ?tema=azul
		if HudMu.tema > 0:
			paleta_tema(HudMu.tema)
	else:
		OURO = Color8(217, 180, 106)
		OURO2 = Color8(138, 106, 46)
		OURO3 = Color8(242, 212, 140)
		TEXTO = Color8(243, 234, 216)
		APAGADO = Color8(143, 134, 118)
		VIDRO = Color8(20, 20, 24, 242)
		FUNDO_CAMPO = Color8(8, 8, 10)
		TITULO = OURO
		RAIO_MAX = 999.0
		TRILHO = Color8(44, 39, 30)

# 14/11 tema (HudMu.tema 1..3; 3 e o padrao): as cores do tema e, no lugar do StyleBoxFlat, as pecas tm_*
# de ferramentas/hud/tema_hud.mjs (material do Meshy). Chamada no fim de paleta(true).
static func paleta_tema(n: int) -> void:
	var c: Array = {1: [Color8(201, 147, 79), Color8(92, 84, 76), Color8(232, 196, 142), Color8(239, 230, 214), Color8(140, 128, 112),
			Color8(22, 16, 12, 245), Color8(11, 8, 6), Color8(232, 205, 160), Color8(40, 32, 26)],
		2: [Color8(217, 168, 95), Color8(110, 80, 40), Color8(241, 210, 154), Color8(243, 231, 207), Color8(150, 132, 108),
			Color8(30, 20, 10, 245), Color8(13, 9, 5), Color8(241, 214, 160), Color8(50, 36, 20)],
		3: [Color8(120, 191, 255), Color8(120, 130, 145), Color8(191, 224, 255), Color8(233, 237, 243), Color8(125, 135, 150),
			Color8(8, 10, 14, 245), Color8(4, 6, 10), Color8(218, 224, 234), Color8(30, 34, 40)]}[n]
	OURO = c[0]; OURO2 = c[1]; OURO3 = c[2]; TEXTO = c[3]; APAGADO = c[4]; VIDRO = c[5]; FUNDO_CAMPO = c[6]
	TITULO = c[7]; TRILHO = c[8]


static func tema() -> bool:
	return HudMu.tema > 0 and HudMu.dream() and azul


# quadro da peca tm_* (botao 64 x 24 em 4 quadros, campo 64 x 18 em 2) como 9 partes
static func peca_tema(n: String, quadro: int, alt: float, m: float, x := 0.0, w := 64.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = HudMu.peca_nova(n)
	s.region_rect = Rect2(x, quadro * alt, w, alt)
	s.set_texture_margin_all(m)
	return s

enum { NORMAL, SOB, APERTADO, DESLIGADO }


static func ligado() -> bool:
	return HudMu.remaster()


static func caixa(fundo: Color, borda: Color, raio: float, largura := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura if borda.a > 0.0 else 0)
	s.set_corner_radius_all(int(minf(raio, RAIO_MAX)))
	s.corner_detail = 6
	s.anti_aliasing = true
	return s


# cores do botao: [fundo, borda, letra]
static func cores(estado: int, tipo := "") -> Array:
	if tema() and tipo != "per":
		return [VIDRO, OURO, APAGADO if estado == DESLIGADO else (Color.WHITE if estado == SOB else TEXTO)]
	if azul and tipo != "per":
		# botao azul das pecas (btn_vazio dream): normal, mouse em cima (mais claro), apertado (mais escuro)
		if estado == DESLIGADO:
			return [Color8(22, 30, 44), Color8(48, 60, 80), Color8(100, 110, 128)]
		var f: Color = [Color8(26, 79, 147), Color8(47, 127, 214), Color8(15, 50, 99)][estado]
		if tipo == "pri":
			f = [Color8(47, 127, 214), Color8(80, 160, 240), Color8(26, 79, 147)][estado]
		return [f, OURO3 if estado == SOB else OURO, Color.WHITE]
	if estado == DESLIGADO:
		return [Color8(20, 20, 23), Color8(58, 52, 40), Color8(92, 86, 73)] if tipo != "pri" else [Color8(58, 52, 40), Color8(74, 66, 50), Color8(108, 99, 82)]
	match tipo:
		"pri":
			return [[Color8(205, 160, 85), Color8(225, 185, 110), Color8(150, 112, 50)][estado], OURO3, Color8(29, 21, 10)]
		"per":
			return [[Color8(150, 25, 35), Color8(190, 40, 50), Color8(100, 15, 22)][estado], Color8(255, 122, 114), Color.WHITE]
	return [[Color8(30, 30, 35), Color8(40, 40, 46), Color8(14, 14, 16)][estado], OURO if estado == SOB else OURO2,
		Color.WHITE if estado == SOB else TEXTO]


static func estilo_botao(estado: int, tipo := "", raio := 8.0) -> StyleBox:
	if tema() and tipo != "per":
		var t := peca_tema("tm_botao", estado, 24, 5)
		t.content_margin_left = 8
		t.content_margin_right = 8
		t.content_margin_top = 3
		t.content_margin_bottom = 3
		return t
	var c := cores(estado, tipo)
	var s := caixa(c[0], c[1], raio)
	if estado == SOB:
		s.shadow_color = Color(OURO3 if tipo == "pri" else OURO, 0.35) if tipo != "per" else Color(0.9, 0.2, 0.25, 0.35)
		s.shadow_size = 3
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


# botao desenhado: pilula (raio = metade da altura) ou caixa, com o brilho de vidro na metade de cima
static func botao(ci: CanvasItem, r: Rect2, estado: int, tipo := "", raio := -1.0) -> void:
	if raio < 0:
		raio = r.size.y / 2.0
	ci.draw_style_box(estilo_botao(estado, tipo, raio), r)
	if estado != DESLIGADO and estado != APERTADO and not tema():
		# brilho fino colado no aro de cima (largo demais vira uma faixa cinza nos botoes pequenos)
		raio = minf(raio, RAIO_MAX)
		var b := Rect2(r.position.x + raio * 0.6 + 1, r.position.y + 1.2, r.size.x - raio * 1.2 - 2, minf(r.size.y * 0.3, 4.0))
		var alfa := 0.2 if azul else (0.07 if tipo == "" else 0.18)
		ci.draw_style_box(caixa(Color(1, 1, 1, alfa), Color(0, 0, 0, 0), b.size.y / 2.0), b)


# fundo de janela: vidro escuro, aro dourado, sombra
static func painel(raio := 10.0) -> StyleBox:
	if tema():
		var t := peca_tema("jm_moldura", 0, 64, 8)
		return t
	var s := caixa(VIDRO, OURO2, raio)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 6
	return s


static func campo(foco := false, raio := 7.0) -> StyleBox:
	if tema():
		var t := peca_tema("tm_campo", 1 if foco else 0, 18, 4)
		t.content_margin_left = 5
		t.content_margin_right = 5
		t.content_margin_top = 1
		t.content_margin_bottom = 1
		return t
	var s := caixa(FUNDO_CAMPO, OURO if foco else (OURO2 if azul else Color8(58, 51, 38)), raio)
	s.content_margin_left = 5
	s.content_margin_right = 5
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	return s


# caixa de marcar: quadradinho de canto redondo, ponto dourado quando marcada
static func marcar(ci: CanvasItem, r: Rect2, marcado: bool) -> void:
	ci.draw_style_box(caixa(FUNDO_CAMPO, OURO if marcado else OURO2, 2.0), r)
	if marcado:
		ci.draw_style_box(caixa(OURO, Color(0, 0, 0, 0), 1.5), r.grow(-r.size.x * 0.25))


# linha dourada que some nas pontas (embaixo do titulo)
static func friso(ci: CanvasItem, a: Vector2, b: Vector2, alfa := 1.0) -> void:
	var m := (a + b) / 2.0
	var cl := Color(OURO, 0.0)
	var c := Color(OURO, alfa)
	var h := Vector2(0, 0.8)
	ci.draw_polygon(PackedVector2Array([a, m, m + h, a + h]), PackedColorArray([cl, c, c, cl]))
	ci.draw_polygon(PackedVector2Array([m, b, b + h, m + h]), PackedColorArray([c, cl, cl, c]))


# X de fechar redondo
static func fechar(ci: CanvasItem, r: Rect2, sob: bool) -> void:
	botao(ci, r, SOB if sob else NORMAL, "", r.size.y / 2.0)
	var c := r.get_center()
	var d := r.size.x * 0.2
	var cor := Color.WHITE if sob else OURO
	ci.draw_line(c + Vector2(-d, -d), c + Vector2(d, d), cor, 1.0, true)
	ci.draw_line(c + Vector2(d, -d), c + Vector2(-d, d), cor, 1.0, true)
