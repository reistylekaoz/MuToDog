class_name LivroSummoner
# Livro da Summoner (Book of Sahamutt, Neil, Lagle: 5,21 a 5,29) na mao esquerda (13/11/2026).
# O cliente NAO desenha o livro no boneco: RenderLinkObject sai logo no comeco quando o item e livro
# (IsSummonerBookModel). O que aparece e o "anel do pulso" (CSummonSystem::CreateEquipEffect_WristRing):
# 4 fitas BITMAP_LIGHT (MODEL_SPEARSKILL tipo 14, largura 18, rastro de 30) girando num Lissajous de
# raio 15 em volta do osso 37 (pulso esquerdo), na cor do nivel do livro; +5 flare, +7 e +9 Shiny02, +12 o
# modelo RingTypeROut (MODEL_SUMMONER_WRISTRING_EFFECT, copiado de efeitos_todos pra efeitos).

const LIVROS := ["5,21", "5,22", "5,23", "5,24", "5,25", "5,26", "5,27", "5,28", "5,29"]


static func e(k: String) -> bool:
	return k in LIVROS


# cor por nivel (switch do CreateEquipEffect_WristRing)
static func cor(nivel: int) -> Color:
	if nivel <= 2:
		return Color(1, 1, 0)
	if nivel <= 4:
		return Color(0.5, 1, 0.5)
	if nivel <= 6:
		return Color(0.5, 0.1, 1)
	if nivel <= 8:
		return Color(1, 0.5, 0)
	if nivel <= 10:
		return Color(1, 0.2, 0.2)
	return Color(0.3, 0.5, 1)


# o anel: no solto (top_level) dentro de 'pai', que some junto quando o livro sai
static func anel(pai: Node3D, b: Boneco, nivel: int) -> EfeitoMU:
	var ef := EfeitoMU.criar(pai)
	ef.top_level = true
	ef.global_transform = Transform3D.IDENTITY
	var c := cor(nivel)
	var pulso := func() -> Vector3: return EfeitoSkill._osso(b, 37)
	for j in 4:
		var semente := randi() % 100000
		var rel: Array = []
		var st := {ult = -1.0}
		var ponto := func(t: float) -> Vector3:
			var f := t * 25.0
			if semente % 2 == 0:
				f = -f
			f += semente * 53731.0
			var a := sin((f + 55555.0) * 0.048)
			var tx := a * cos(f * 0.0613)
			var ty := a * sin(f * 0.0613)
			var tz := cos((f + 55555.0) * 0.048)
			var s2 := sin((f + 11111.0) * 0.1113)
			var c2 := cos((f + 11111.0) * 0.1113)
			var dx := c2 * ty - s2 * tz
			var dy := s2 * ty + c2 * tz
			# MU (x, y, z em cima) -> Godot (x, z, -y); raio 15 = 0,15 tile nos tres eixos
			return Vector3(dx, tx, -dy) * 0.15
		ef.fita("flare01", func():
			var p: Vector3 = pulso.call()
			return rel.map(func(q): return p + q)
		, null, 0.18, c, 1e9, {cauda = 1.0, some = 0.0, entra = 0.0,
			anda = func(p, _k):
				if not is_instance_valid(b):
					p.t = p.vida
					return
				var h: Vector3 = ponto.call(p.t)
				if rel.is_empty() or p.t - st.ult >= EfeitoSkill.T:
					rel.push_front(h)
					st.ult = p.t
					while rel.size() > 30:
						rel.pop_back()
				else:
					rel[0] = h})
	# +5 flare, +7 Shiny02, +9 outro Shiny02 girando, +12 o anel RingTypeROut em volta do pulso
	var segue := func(p, _k):
		if is_instance_valid(b):
			p.no.global_position = pulso.call()
	if nivel >= 5:
		ef.sprite("flare", pulso.call(), 0.64 * 0.7, c, 1e9, {some = 0.0, anda = segue})
	if nivel >= 7:
		ef.sprite("shiny02", pulso.call(), 0.64 * 0.8, c, 1e9, {some = 0.0, anda = segue})
	if nivel >= 9:
		ef.sprite("shiny02", pulso.call(), 0.64, c, 1e9, {some = 0.0, vgiro = deg_to_rad(50.0) * 25.0 / 20.0, anda = segue})
	if nivel >= 12:
		ef.modelo("ringtyperout", pulso.call(), 1.0, c, 1e9, {some = 0.0, anda = func(p, _k):
			if is_instance_valid(b):
				p.no.global_position = pulso.call()
				p.giro = b.global_rotation.y})
	return ef
