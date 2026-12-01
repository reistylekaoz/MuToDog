extends SceneTree
# Vitrine do brilho +7 a +15 (rodada 30, BrilhoMU com o EnchantEffect do S21) girando devagar, pro painel de
# aprovacao (build/web/baixar/aura). Grava quadros; o video sai no ferramentas/aura/gravar.sh. Precisa de Xvfb :77.
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1000x320 --fixed-fps 20 \
#        --script res://testes/brilho_vitrine.gd -- <pasta> <nome> <chave ou "set"> [quadros]

const NIVEIS := [7, 9, 11, 13, 15]
const SET_DK := {2: "7,1", 3: "8,1", 4: "9,1", 5: "10,1", 6: "11,1", 0: "0,14"}


func _item(chave: String) -> Node3D:
	var m: Node3D = await ModelosMU.eu.instanciar(chave)
	if m == null:
		return null
	var holder := Node3D.new()
	var giro := Node3D.new()
	holder.add_child(giro)
	giro.add_child(m)
	m.rotation_degrees = Vector3(0, 90, 120) if not chave.begins_with("6,") else Vector3(-90, 0, 0)
	return holder


# centra e escala o modelo pra caber em "alvo" de altura (o giro fica no centro)
func _encaixar(holder: Node3D, alvo: float) -> void:
	var giro := holder.get_child(0) as Node3D
	var m := giro.get_child(0) as Node3D
	var caixa := AABB()
	var primeira := true
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = m.transform * _ate(mi, m)
		caixa = (t * mi.get_aabb()) if primeira else caixa.merge(t * mi.get_aabb())
		primeira = false
	if primeira or caixa.size.y <= 0.0:
		return
	var esc := alvo / maxf(maxf(caixa.size.x, caixa.size.y), caixa.size.z)
	m.scale *= esc
	m.position = -(caixa.get_center() * esc)


static func _ate(n: Node3D, raiz: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0] + "/" + a[1]
	var chave: String = a[2]
	var n: int = int(a[3]) if a.size() > 3 else 80
	root.add_child(ModelosMU.new())
	await process_frame
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.04, 0.06, 0.1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.4, 0.42, 0.5)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -130, 0)
	sol.light_energy = 0.9
	raiz.add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 30
	raiz.add_child(cam)
	var giros: Array[Node3D] = []
	var passo := 2.2 if chave == "set" else 3.4
	var x := -2.0 * passo
	for nv: int in NIVEIS:
		if chave == "set":
			var b := Boneco.da_classe(4)
			raiz.add_child(b)
			b.position = Vector3(x, 0, 0)
			var eq := SET_DK.duplicate()
			eq["niveis"] = {0: nv, 2: nv, 3: nv, 4: nv, 5: nv, 6: nv}
			b.vestir(eq)
			b.tocar("parado")
			giros.append(b)
		else:
			var it := await _item(chave)
			if it == null:
				print("SEM MODELO ", chave)
				quit(1)
				return
			raiz.add_child(it)
			_encaixar(it, 2.5)
			it.position = Vector3(x, 1.6, 0)
			BrilhoMU.aplicar(it, chave, nv)
			giros.append(it.get_child(0))
		x += passo
	if chave == "set":
		cam.transform = Transform3D(Basis(), Vector3(0, 1.4, 6.6)).looking_at(Vector3(0, 0.95, 0))
	else:
		cam.transform = Transform3D(Basis(), Vector3(0, 1.8, 10.5)).looking_at(Vector3(0, 1.6, 0))
	DirAccess.make_dir_recursive_absolute(pasta)
	for i in 20:
		await process_frame
	for i in n:
		for g in giros:
			g.rotation_degrees.y = 360.0 * i / n   # uma volta no video inteiro, emenda no loop
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%04d.png" % [pasta, i])
		await process_frame
	print("GRAVOU ", a[1])
	quit()
