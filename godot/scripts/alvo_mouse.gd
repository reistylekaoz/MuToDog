class_name AlvoMouse
# Quem esta debaixo do mouse (SelectCharacter do Selection.cpp): o raio da camera contra uma caixa
# de colisao maior que o corpo (no cliente e a OBB do BoundingBox, -60..+40 em volta do pe, ~1 tile
# de largura pra qualquer tamanho). Aqui um cilindro em pe no pe do boneco, com folga: raio
# max(RAIO_MIN, altura * RAIO_ALTURA), um pouco abaixo do pe ate um pouco acima da cabeca.
# Prioridade do cliente (sem Alt): monstro, depois jogador, depois NPC. No mesmo grupo ganha o
# mais perto do centro do raio (o mais no meio do clique); empate, o mais perto da camera.
# Ate 13/11 era um retangulo na tela do pe a cabeca, de 0,45 x a altura de largura (meio corpo).

const RAIO_MIN := 0.6       # tiles (metros): 1,2 de largura num boneco de 1,9
const RAIO_ALTURA := 0.32
const RAIO_MAX := 3.0
const ACIMA := 1.1          # da altura
const ACIMA_FOLGA := 0.15
const ABAIXO := 0.15


static func raio(altura: float) -> float:
	return clampf(altura * RAIO_ALTURA, RAIO_MIN, RAIO_MAX)


static func grupo(tipo: String) -> int:
	match tipo:
		"monstro":
			return 0
		"jogador":
			return 1
	return 2


# quanto o raio (o, d normalizado) passa do eixo do cilindro em pe no ponto pe: 0 no centro, 1 na borda;
# -1 se nao acerta
static func acerto(o: Vector3, d: Vector3, pe: Vector3, altura: float) -> float:
	var r := raio(altura)
	var baixo := pe.y - ABAIXO
	var alto := pe.y + altura * ACIMA + ACIMA_FOLGA
	var ox := o.x - pe.x
	var oz := o.z - pe.z
	var a := d.x * d.x + d.z * d.z
	var b := 2.0 * (ox * d.x + oz * d.z)
	var c := ox * ox + oz * oz - r * r
	var t0 := -INF
	var t1 := INF
	if a < 1e-8:
		if c > 0.0:
			return -1.0
	else:
		var disc := b * b - 4.0 * a * c
		if disc < 0.0:
			return -1.0
		var s := sqrt(disc)
		t0 = (-b - s) / (2.0 * a)
		t1 = (-b + s) / (2.0 * a)
	# faixa de altura
	if absf(d.y) < 1e-8:
		if o.y < baixo or o.y > alto:
			return -1.0
	else:
		var ta := (baixo - o.y) / d.y
		var tb := (alto - o.y) / d.y
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	t0 = maxf(t0, 0.0)
	if t0 > t1:
		return -1.0
	var tm := clampf(-b / (2.0 * a), t0, t1) if a >= 1e-8 else t0
	return Vector2(ox + d.x * tm, oz + d.z * tm).length() / r


# candidatos: [{e, pe, altura, tipo}] (o que o jogo.gd monta); devolve o escolhido ou null
static func escolher(o: Vector3, d: Vector3, candidatos: Array):
	var melhor = null
	var chave := Vector3(INF, INF, INF)
	for c in candidatos:
		var s := acerto(o, d, c.pe, c.altura)
		if s < 0.0:
			continue
		var k := Vector3(grupo(c.tipo), s, o.distance_to(c.pe))
		if k < chave:
			chave = k
			melhor = c.e
	return melhor
