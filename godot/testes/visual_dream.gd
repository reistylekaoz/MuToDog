extends SceneTree
# Confere sem tela o visual dos mapas no jeito do MuDream (06/11): os 5 shaders do mapa tem o piso (0 = o
# original), a Lorencia ganha piso e neblina clara, os fechados ficam escuros, ?visual=classico desliga, o
# Devias tem o piso dele, Dungeon, Lost Tower e Atlans (ate o level 100) e todo o resto dos fechados tem piso escuro, a Lorencia troca o chao (laje, trilha e entalhe claros) e todo efeito somado ignora a neblina (senao vira quadrado no chao).
# Uso: $G --headless --path . --script res://testes/visual_dream.gd   (termina com "falhas: 0")

var falhas := 0


func confere(nome: String, ok: bool) -> void:
	print(("  ok    " if ok else "  FALHA ") + nome)
	if not ok:
		falhas += 1


func mundo_falso(numero: int) -> Node3D:
	var m := Node3D.new()
	m.set_script(load("res://scripts/mundo.gd"))
	m.numero = numero
	m.mu = Node3D.new()
	m.add_child(m.mu)
	var t := MeshInstance3D.new()
	t.name = "Terreno"
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/terreno.gdshader")
	t.material_override = mt
	m.mu.add_child(t)
	var g := MeshInstance3D.new()
	g.name = "Grama0"
	var mg := ShaderMaterial.new()
	mg.shader = load("res://scripts/grama.gdshader")
	g.material_override = mg
	m.mu.add_child(g)
	var mo := ShaderMaterial.new()
	mo.shader = load("res://scripts/objeto.gdshader")
	m.materiais[StandardMaterial3D.new()] = mo
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = Environment.new()
	we.environment.fog_density = 0.012
	m.add_child(we)
	return m


func pisos(m: Node3D) -> Array:
	var t: ShaderMaterial = m.mu.get_node("Terreno").material_override
	var g: ShaderMaterial = m.mu.get_node("Grama0").material_override
	var o: ShaderMaterial = m.materiais.values()[0]
	return [t.get_shader_parameter("piso"), g.get_shader_parameter("piso"), o.get_shader_parameter("piso")]


func _init() -> void:
	for s in ["terreno", "terreno_polido", "objeto", "objeto_polido", "grama"]:
		var sh: Shader = load("res://scripts/%s.gdshader" % s)
		confere("%s tem o piso" % s, sh.code.contains("uniform vec3 piso = vec3(0.0);") and sh.code.contains("levanta("))
	var p := Vector3(VisualDream.PISO.r, VisualDream.PISO.g, VisualDream.PISO.b)
	VisualDream.ler({})
	confere("liga sozinho", VisualDream.ligado)
	var lor := mundo_falso(1)
	VisualDream.aplicar(lor)
	confere("Lorencia: chao, grama e objeto com o piso", pisos(lor).all(func(v): return v == p))
	var env: Environment = lor.get_node("WorldEnvironment").environment
	confere("Lorencia: neblina rala e clara", is_equal_approx(env.fog_density, VisualDream.NEBLINA) and env.fog_light_color.b > 0.3)
	var dev := mundo_falso(3)
	VisualDream.aplicar(dev)
	var pd: Color = VisualDream.PISO_MAPA[3]
	confere("Devias com o piso dele", pisos(dev)[0] == Vector3(pd.r, pd.g, pd.b))
	var dun := mundo_falso(10)   # Devil Square (evento): piso dos fechados e neblina escura mais rala
	var neb_antes: Color = dun.get_node("WorldEnvironment").environment.fog_light_color
	VisualDream.aplicar(dun)
	var pe: Color = VisualDream.FECHADOS[10]
	confere("Devil Square com o piso dele", pisos(dun).all(func(v): return v == Vector3(pe.r, pe.g, pe.b)))
	confere("evento com a neblina escura e rala", is_equal_approx(dun.get_node("WorldEnvironment").environment.fog_density, VisualDream.NEBLINA) and dun.get_node("WorldEnvironment").environment.fog_light_color == neb_antes)
	# chao claro: a Lorencia usa dados/mundo1/dream/tiles (chao_dream.py) nos tiles 2, 3 e 4 e o original no resto
	lor.pasta = "res://dados/mundo1/"
	confere("Lorencia: laje 3 clara", VisualDream.tile(lor, 3) == "res://dados/mundo1/dream/tiles/3.png")
	confere("Lorencia: trilha 2 e entalhe 4 claros", VisualDream.tile(lor, 2).contains("/dream/") and VisualDream.tile(lor, 4).contains("/dream/"))
	confere("Lorencia: grama 0 original", VisualDream.tile(lor, 0) == "res://dados/mundo1/tiles/0.png")
	var img := (load(VisualDream.tile(lor, 3)) as Texture2D).get_image()
	var media := 0.0
	for y in range(0, img.get_height(), 16):
		for x in range(0, img.get_width(), 16):
			media += img.get_pixel(x, y).get_luminance()
	media /= (img.get_height() / 16) * (img.get_width() / 16)
	confere("laje clara mas sem estourar com o brilho 2 (media %.2f)" % media, media > 0.4 and media < 0.56)
	dun.pasta = "res://dados/mundo10/"
	confere("evento com o chao dele (sem chao claro)", VisualDream.tile(dun, 3) == "res://dados/mundo10/tiles/3.png")
	# fechados de caca ate o level 100: Dungeon, Lost Tower e Atlans com piso escuro e neblina escura
	for n in [2, 5, 8, 25, 66, 70]:
		var fe := mundo_falso(n)
		var cor_antes: Color = fe.get_node("WorldEnvironment").environment.fog_light_color
		VisualDream.aplicar(fe)
		var pf: Vector3 = pisos(fe)[0]
		confere("mundo %d: piso escuro (%s)" % [n, pf], pf.x > 0.1 and pf.y < 0.35 and pf.y < p.y)
		confere("mundo %d: neblina segue escura" % n, fe.get_node("WorldEnvironment").environment.fog_light_color == cor_antes)
		fe.free()
	VisualDream.ler({"visual": "classico"})
	confere("?visual=classico: chao original", VisualDream.tile(lor, 3) == "res://dados/mundo1/tiles/3.png")
	var cla := mundo_falso(1)
	VisualDream.aplicar(cla)
	confere("?visual=classico: Lorencia como antes", pisos(cla).all(func(v): return v == Vector3.ZERO) and not VisualDream.vale(1))
	VisualDream.ler({})
	# efeito somado sem neblina: shader com blend_add tem fog_disabled e material padrao somado tem disable_fog
	var sem := []
	for f in DirAccess.get_files_at("res://scripts"):
		if not (f.ends_with(".gd") or f.ends_with(".gdshader")):
			continue
		var linhas := FileAccess.get_file_as_string("res://scripts/" + f).split("\n")
		for i in linhas.size():
			var l: String = linhas[i]
			if l.contains("render_mode") and l.contains("blend_add") and not l.contains("fog_disabled"):
				sem.append("%s:%d" % [f, i + 1])
			if l.contains(".blend_mode = BaseMaterial3D.BLEND_MODE_ADD"):
				var v := l.strip_edges().get_slice(".", 0)
				var perto := "\n".join(linhas.slice(maxi(0, i - 8), i + 9))
				if not perto.contains(v + ".disable_fog = true"):
					sem.append("%s:%d" % [f, i + 1])
	confere("efeito somado ignora a neblina %s" % [sem], sem.is_empty())
	for m in [lor, dev, dun, cla]:
		m.free()
	print("falhas: %d" % falhas)
	quit(1 if falhas > 0 else 0)
