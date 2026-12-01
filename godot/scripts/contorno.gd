class_name Contorno
# Contorno colorido em volta do boneco com o mouse em cima (Select = 1 no RenderCharacter do cliente).
# Cores do ZzzObject.cpp (BodyLight das duas passadas somadas): NPC (0,16 0,7 0) por dentro e
# (0,02 0,1 0) por fora; monstro e jogador (0,7 0,07 0) e (0,1 0,01 0). O cliente soma a cor; aqui ela e
# misturada (a de dentro quase opaca, a de fora meio transparente), que somada no chao claro do VisualDream
# o vermelho virava rosa.
# Pega todas as malhas do no (corpo, arma, asa, montaria); o brilho do item que ja estiver no
# material_overlay vai junto no next_pass e volta quando o mouse sai.

const SHADER := preload("res://scripts/contorno.gdshader")
const MARCA := preload("res://scripts/contorno_marca.gdshader")
const NPC := Color(0.16, 0.7, 0.0)
const MONSTRO := Color(0.7, 0.07, 0.0)
const ALFA_FORA := 0.55
const ALFA_DENTRO := 0.9
const LARGO := 0.035         # espessura de fora, da altura do boneco
const FINO := 0.014          # espessura de dentro
const MINIMO := 0.03         # metros (a de fora)
const PX_FORA := 4.5         # e no minimo isso de pixels (tela de 720), que a camera do jogo fica longe
const PX_DENTRO := 2.5


static func cor_de(tipo: String) -> Color:
	return NPC if tipo in ["npc", "guarda"] else MONSTRO


# metros por pixel (tela de 720 de altura) onde o boneco esta; 0 sem camera
static func metro_por_pixel(no: Node) -> float:
	var cam := no.get_viewport().get_camera_3d() if no.is_inside_tree() else null
	if cam == null or not (no is Node3D):
		return 0.0
	var d := cam.global_position.distance_to((no as Node3D).global_position)
	if cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return cam.size / 720.0
	return 2.0 * d * tan(deg_to_rad(cam.fov) * 0.5) / 720.0


static func par(cor: Color, altura: float, depois: Material = null, mpp := 0.0) -> ShaderMaterial:
	var marca := ShaderMaterial.new()
	marca.shader = MARCA
	marca.render_priority = 10
	var fora := ShaderMaterial.new()
	fora.render_priority = 11
	fora.shader = SHADER
	var viva: Color = cor / maxf(cor.r, maxf(cor.g, cor.b))
	fora.set_shader_parameter("cor", Color(viva, ALFA_FORA))
	fora.set_shader_parameter("espessura", maxf(maxf(altura * LARGO, MINIMO), PX_FORA * mpp))
	var dentro := ShaderMaterial.new()
	dentro.shader = SHADER
	dentro.set_shader_parameter("cor", Color(viva.lightened(0.25), ALFA_DENTRO))
	dentro.set_shader_parameter("espessura", maxf(maxf(altura * FINO, MINIMO * 0.4), PX_DENTRO * mpp))
	dentro.render_priority = 11
	marca.next_pass = fora
	fora.next_pass = dentro
	dentro.next_pass = depois
	return marca


# cor null tira
static func aplicar(no: Node, cor, altura: float) -> void:
	if no == null or not is_instance_valid(no):
		return
	var lista: Array = no.find_children("*", "MeshInstance3D", true, false)
	if no is MeshInstance3D:
		lista.append(no)
	var mpp := metro_por_pixel(no)
	var comum: ShaderMaterial = par(cor, altura, null, mpp) if cor != null else null
	for mi: MeshInstance3D in lista:
		if mi.mesh == null or mi.material_override != null or mi.has_meta("brilho_exc"):
			continue
		var meu = mi.get_meta("contorno") if mi.has_meta("contorno") else null
		var orig = mi.get_meta("contorno_orig") if mi.has_meta("contorno_orig") else null
		if meu != null and mi.material_overlay != meu:
			orig = mi.material_overlay   # alguem trocou o overlay (brilho do item novo): esse e o que fica
			meu = null
		if meu == null:
			orig = mi.material_overlay
		if cor == null:
			if meu != null:
				mi.material_overlay = orig
			mi.remove_meta("contorno")
			mi.remove_meta("contorno_orig")
			continue
		var m: ShaderMaterial = par(cor, altura, orig, mpp) if orig else comum
		mi.set_meta("contorno", m)
		mi.set_meta("contorno_orig", orig)
		mi.material_overlay = m
