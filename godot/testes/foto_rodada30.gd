extends SceneTree
# Fotos da rodada 30 (brilho dos itens pelo EnchantEffect S21). Precisa de tela (Xvfb :77).
# Uso: DISPLAY=:77 $G --path . --rendering-driver opengl3 --resolution 1400x600 --script res://testes/foto_rodada30.gd -- <pasta>
# Sai:
#   <pasta>/lightning-sword.png   Lightning Sword +7, +9, +11, +13, +15 (o brilho azul 0 127 255 do S21)
#   <pasta>/item-varias-malhas.png  um objeto de varias malhas, uma cor por malha (nenhum item nosso tem >1 malha
#                                   ainda, entao a demo junta 4 copias da espada num so item e usa a entrada 0,94
#                                   do EnchantEffect, que tem 4 cores)

var saida := "/tmp"


func _ambiente() -> Node3D:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.06, 0.07, 0.1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.4, 0.42, 0.5)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	raiz.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -130, 0)
	sol.light_energy = 0.9
	raiz.add_child(sol)
	return raiz


# o modelo do item, em pe, centrado, escalado pra caber em "alvo" de altura
func _item(chave: String) -> Node3D:
	var m: Node3D = await ModelosMU.eu.instanciar(chave)
	if m == null:
		return null
	var holder := Node3D.new()
	holder.add_child(m)
	return holder


func _encaixar(holder: Node3D, alvo := 3.2) -> void:
	# caixa do modelo (no espaco do filho ja rotacionado) e re-centra no pivo, altura = alvo
	var filho := holder.get_child(0) as Node3D
	var caixa := AABB()
	var primeira := true
	for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = filho.transform * _ate(mi, filho)
		caixa = (t * mi.get_aabb()) if primeira else caixa.merge(t * mi.get_aabb())
		primeira = false
	if primeira or caixa.size.y <= 0.0:
		return
	var esc := alvo / caixa.size.y
	filho.scale *= esc
	filho.position = -(caixa.get_center() * esc)


static func _ate(n: Node3D, raiz: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != raiz:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


func _init() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		saida = OS.get_cmdline_user_args()[0]
	root.add_child(ModelosMU.new())
	await process_frame

	# === Lightning Sword +7 .. +15 ===
	var raiz := _ambiente()
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.fov = 38
	var niveis := [7, 9, 11, 13, 15]
	var x := -8.0
	for nv: int in niveis:
		var it := await _item("0,14")
		if it:
			raiz.add_child(it)
			# a espada do MU vem deitada; de pe e virada pra camera
			(it.get_child(0) as Node3D).rotation_degrees = Vector3(0, 90, 120)
			_encaixar(it, 3.4)
			it.position = Vector3(x, 1.8, 0)
			BrilhoMU.aplicar(it, "0,14", nv)
			var r := Label3D.new()
			r.text = "+%d" % nv
			r.font_size = 110
			r.pixel_size = 0.004
			r.modulate = Color(0.8, 0.9, 1.0)
			r.position = Vector3(x, -0.6, 0)
			raiz.add_child(r)
		x += 4.0
	cam.transform = Transform3D(Basis(), Vector3(0, 1.6, 12.5)).looking_at(Vector3(0, 1.4, 0))
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida + "/lightning-sword.png")
	print("FOTO lightning-sword.png")
	raiz.free()
	await process_frame

	# === um objeto de varias malhas (uma cor por malha) ===
	var r2 := _ambiente()
	var cam2 := Camera3D.new()
	r2.add_child(cam2)
	cam2.fov = 40
	var obj := Node3D.new()
	r2.add_child(obj)
	# 4 copias da espada, viram as 4 malhas de um "item" (chave 0,94: 4 cores no EnchantEffect)
	var xi := -3.0
	for i in 4:
		var m: Node3D = await ModelosMU.eu.instanciar("0,14")
		if m:
			m.rotation_degrees = Vector3(0, 90, 120)
			m.scale = Vector3.ONE * 0.09
			m.position = Vector3(xi, 0, 0)
			obj.add_child(m)
		xi += 2.0
	BrilhoMU.aplicar(obj, "0,94", 15)
	var leg := Label3D.new()
	leg.text = "0,94: uma cor por malha (S21 EnchantEffect)"
	leg.font_size = 64
	leg.pixel_size = 0.004
	leg.modulate = Color(0.85, 0.9, 1.0)
	leg.position = Vector3(0, -2.6, 0)
	r2.add_child(leg)
	cam2.transform = Transform3D(Basis(), Vector3(0, 0.9, 13.5)).looking_at(Vector3(0, 0.3, 0))
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(saida + "/item-varias-malhas.png")
	print("FOTO item-varias-malhas.png")
	quit()
