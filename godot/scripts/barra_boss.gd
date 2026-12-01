class_name BarraBoss
extends Control
# Barra do boss no topo da tela (06/11/2026, pedido do Murilo: a barra do MuDream quando a batalha comeca, e embaixo
# dela o nick de quem esta vencendo a disputa de dano). O servidor (DisputaDano.cs) manda C1 FA 01 a cada meio
# segundo pra quem esta a ate 20 tiles do boss e C1 FA 02 no fim. Quem tem mais dano acumulado leva o drop; morreu ou
# ficou mais de 5 s longe (15 tiles), perde o dano e o segundo assume.
# Desenho em 640 de largura (como a placa do topo): nome, barra de vida com o rastro do dano, a coroa com o lider e,
# embaixo, o meu dano e a minha posicao. Some 2 s depois do ultimo pacote (saiu de perto).

const NOMES := {
	900: "Séphora, Rainha das Cinzas",
	# bosses da Dungeon das 3 etapas (15/11)
	916: "Rainha Larva", 919: "Lorde Arqueiro de Osso", 923: "Rainha Górgona do Abismo",
	# os 7 reflexos do Kundun (Kalima 1 a 7) viram so "Kundun" na barra
	161: "Kundun", 181: "Kundun", 189: "Kundun", 197: "Kundun", 267: "Kundun", 338: "Kundun", 275: "Kundun",
}
var nomes_monstros := {}   # numero -> [nome, tipo] (o monstros do jogo)
# quantas barras de vida cada boss tem (06/11, Murilo: "essa em questão seria 10 barras, e tivesse um marcador na barra,
# 10X, 9X [...] até a ultima barra onde fica igual"). Cada barra e vida_max / BARRAS; a de baixo aparece com a cor da
# proxima e a ultima (1) e a vermelha sem marcador. Todo boss grande (rodada 30) tem barra no topo: os de evento com 10
# barras (Kundun, Selupan, Medusa, Balgass, Erohim, Red Dragon, Death King, White Wizard e os dourados das invasoes).
# Numeros que o jogo nao tem ainda (Medusa, Death King) ficam anotados pra quando o monstro existir.
const BARRAS := {
	900: 10,                                                   # Séphora (boss da casa)
	916: 10, 919: 10, 923: 10,                                 # bosses da Dungeon das 3 etapas
	161: 10, 181: 10, 189: 10, 197: 10, 267: 10, 338: 10, 275: 10,   # Kundun (Illusion of Kundun 1 a 7)
	459: 10,                                                   # Selupan (Raklion)
	349: 10,                                                   # Balgass (Barracks of Balgass)
	295: 10,                                                   # Erohim
	44: 10,                                                    # Red Dragon (invasao)
	135: 10,                                                   # White Wizard (invasao de Crywolf)
	# Medusa e Death King: sem numero no jogo ainda (entram aqui com 10 quando existirem)
}
# cor de cada barra, da 1 (a ultima, vermelha) pra cima; passou de 10, repete
const CORES := [Color8(150, 16, 24), Color8(196, 92, 20), Color8(190, 150, 20), Color8(70, 140, 40), Color8(24, 130, 120),
	Color8(30, 90, 170), Color8(90, 50, 170), Color8(150, 40, 140), Color8(30, 160, 200), Color8(200, 50, 110)]
const DOURADO := Color8(255, 200, 70)
const VERDE := Color8(120, 230, 120)
const BARRA := Rect2(200, 32, 240, 10)
const SOME_MS := 2000
const FIM_MS := 6000

var dados := {}
var _rastro := 1.0           # fracao da vida que o rastro claro ainda mostra (desce devagar atras da barra)
var _ultimo_ms := 0
var _lider_antes := ""
var _troca_ms := -100000     # quando o lider mudou (pisca a linha)
var _fim := ""               # texto do fim ("Séphora derrotada! ...")
var _fim_ms := 0
var _sans: FontVariation


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var v := get_viewport_rect().size
	scale = Vector2.ONE * v.x / 640.0
	position = Vector2.ZERO
	size = Vector2(640, 70)


# C1 FA 01
func atualizar(d: Dictionary) -> void:
	var novo: bool = dados.is_empty() or dados.get("id") != d.id
	dados = d
	_fim = ""
	_ultimo_ms = Time.get_ticks_msec()
	var f := fracao()
	if novo:
		_rastro = f
		_lider_antes = d.lider
	if d.lider != _lider_antes:
		_lider_antes = d.lider
		_troca_ms = _ultimo_ms
		print("TESTE boss lider agora %s (%d de dano)" % [d.lider, d.dano_lider])
	_rastro = maxf(_rastro, f)
	if not visible:
		print("TESTE boss barra %s vida %d/%d" % [nome_boss(), d.vida, d.vida_max])
	visible = true
	queue_redraw()


# C1 FA 02: 0 o boss morreu (vencedor = quem leva o drop), 1 ninguem mais na disputa
func fim(id: int, resultado: int, vencedor: String) -> void:
	if dados.is_empty() or dados.get("id") != id:
		return
	if resultado == 0:
		_fim = "%s derrotada! O drop é de %s" % [nome_boss().get_slice(",", 0), vencedor] if vencedor != "" else "%s derrotada!" % nome_boss().get_slice(",", 0)
		_fim_ms = Time.get_ticks_msec()
		dados.vida = 0
		print("TESTE boss fim: %s" % _fim)
	else:
		dados = {}
		visible = false
	queue_redraw()


func nome_boss() -> String:
	var n := int(dados.get("numero", 0))
	if NOMES.has(n):
		return NOMES[n]
	# dourado boss (08/11): o nome do monstro (dados/monstros.json, o jogo passa em nomes_monstros)
	if nomes_monstros.has(str(n)):
		return str(nomes_monstros[str(n)][0])
	return "Boss"


func fracao() -> float:
	return clampf(float(dados.get("vida", 0)) / float(maxi(1, int(dados.get("vida_max", 1)))), 0.0, 1.0)


func barras() -> int:
	# 08/11: os dourados marcados como boss no painel tambem tem 10 (o servidor so manda a barra de boss)
	return int(BARRAS.get(int(dados.get("numero", 0)), 10))


# em que barra a vida esta (barras .. 1; 0 morto) e quanto dessa barra ainda tem (0..1), pra fracao f da vida toda
static func camada(f: float, n: int) -> Array:
	if f <= 0.0:
		return [0, 0.0]
	var c := clampi(ceili(f * n - 0.000001), 1, n)
	return [c, clampf(f * n - (c - 1), 0.0, 1.0)]


static func cor(c: int) -> Color:
	return CORES[(c - 1) % CORES.size()] if c >= 1 else CORES[0]


static func milhar(n: int) -> String:
	var s := str(absi(n))
	var r := ""
	while s.length() > 3:
		r = "." + s.right(3) + r
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + r


func _process(dt: float) -> void:
	if not visible:
		return
	var agora := Time.get_ticks_msec()
	if _fim != "":
		if agora - _fim_ms > FIM_MS:
			dados = {}
			_fim = ""
			visible = false
	elif agora - _ultimo_ms > SOME_MS:
		dados = {}
		visible = false
		return
	# o rastro desce no ritmo de uma barra (nao da vida toda) e nunca passa do topo da barra de agora
	var n := barras()
	var f := fracao()
	_rastro = minf(move_toward(_rastro, f, dt * 0.35 / n), float(camada(f, n)[0]) / n)
	queue_redraw()


func _texto(f: Font, p: Vector2, s: String, tam: float, cor: Color, alinha := HORIZONTAL_ALIGNMENT_CENTER, larg := 640.0) -> void:
	# no tamanho da tela (escala 1) pra nao borrar, com sombra e contorno como a placa do topo
	var k := scale.x
	draw_set_transform(p, 0.0, Vector2(1.0 / k, 1.0 / k))
	var t := maxi(roundi(tam * k), 1)
	var l := larg * k
	draw_string_outline(f, Vector2(1.5, 1.5), s, alinha, l, t, maxi(roundi(1.6 * k), 1), Color(0, 0, 0, 0.75))
	draw_string(f, Vector2(1.5, 1.5), s, alinha, l, t, Color(0, 0, 0, 0.9))
	draw_string_outline(f, Vector2.ZERO, s, alinha, l, t, maxi(roundi(1.6 * k), 1), Color(0, 0, 0, 0.9))
	draw_string(f, Vector2.ZERO, s, alinha, l, t, cor)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# uma barra de vida: a cor e o brilho em cima
func _faixa(r: Rect2, c: Color) -> void:
	if r.size.x <= 0.0:
		return
	draw_rect(r, c)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.45)), c.lightened(0.25))


func _coroa(c: Vector2, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 2), c + Vector2(-4, -2.5), c + Vector2(-2, -0.5), c + Vector2(0, -3.5),
		c + Vector2(2, -0.5), c + Vector2(4, -2.5), c + Vector2(4, 2)]), cor)


func _draw() -> void:
	if dados.is_empty():
		return
	if _sans == null:
		_sans = FontVariation.new()
		_sans.base_font = get_theme_default_font()
		_sans.variation_embolden = 0.7
	var agora := Time.get_ticks_msec()
	# nome
	_texto(_sans, Vector2(0, BARRA.position.y - 3), nome_boss(), 7.0, Color8(255, 226, 160))
	# moldura, rastro e vida
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.04, 0.02, 0.03, 0.85)
	fundo.border_color = Color(DOURADO, 0.8)
	fundo.set_border_width_all(1)
	fundo.set_corner_radius_all(1)
	draw_style_box(fundo, BARRA.grow(1.0))
	var dentro := BARRA
	var f := fracao()
	var n := barras()
	var cam: Array = camada(f, n)
	var c: int = cam[0]
	# embaixo, a barra seguinte inteira (na cor dela); o rastro so dentro da barra de agora
	if c > 1:
		_faixa(dentro, cor(c - 1))
	var rastro := clampf(_rastro * n - (c - 1), 0.0, 1.0) if c >= 1 else _rastro
	draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * rastro, dentro.size.y)), Color8(255, 236, 200, 200))
	if c >= 1:
		_faixa(Rect2(dentro.position, Vector2(dentro.size.x * float(cam[1]), dentro.size.y)), cor(c))
	if c > 1:
		# marcador da barra: 10X, 9X ... 2X (a ultima fica sem)
		var m := Rect2(BARRA.position.x - 21, BARRA.position.y - 1, 19, BARRA.size.y + 2)
		var caixa := StyleBoxFlat.new()
		caixa.bg_color = Color(cor(c).darkened(0.35), 0.95)
		caixa.border_color = Color(DOURADO, 0.8)
		caixa.set_border_width_all(1)
		caixa.set_corner_radius_all(1)
		draw_style_box(caixa, m)
		_texto(_sans, Vector2(m.position.x, m.position.y + 8.2), "%dX" % c, 6.4, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, m.size.x)
	_texto(get_theme_default_font(), Vector2(0, BARRA.position.y + 7.4),
		"%s / %s  (%d%%)" % [milhar(dados.vida), milhar(dados.vida_max), ceili(f * 100.0) if f > 0.0 else 0], 5.4, Color(1, 1, 1))
	var y := BARRA.end.y + 9.0
	if _fim != "":
		_texto(_sans, Vector2(0, y), _fim, 6.4, DOURADO)
		return
	# boss da Dungeon das 3 etapas (15/11, DungeonEtapasContext): sem disputa de dano, so a vida
	if str(dados.get("lider", "")) == "" and int(dados.posicao) == 0:
		return
	# quem tem o direito ao drop (pisca 1,2 s quando troca)
	var pisca: bool = agora - _troca_ms < 1200 and (agora / 150) % 2 == 0
	var eu: bool = int(dados.posicao) == 1
	var cor_lider := Color(1, 1, 1) if pisca else (VERDE if eu else DOURADO)
	var linha := "Direito ao drop: %s  ·  %s de dano" % ["você" if eu else dados.lider, milhar(dados.dano_lider)]
	var larg := _sans.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
	_coroa(Vector2(320 - larg / 2.0 - 7.0, y - 2.0), cor_lider)
	_texto(_sans, Vector2(0, y), linha, 6.0, cor_lider)
	# eu
	var meu: String = "Seu dano: %s  ·  %dº de %d" % [milhar(dados.meu_dano), dados.posicao, dados.quantos] if int(dados.posicao) > 0 \
		else "Você ainda não está na disputa: bata na %s" % nome_boss().get_slice(",", 0)
	_texto(get_theme_default_font(), Vector2(0, y + 8.0), meu, 5.2, Color8(200, 205, 220))
