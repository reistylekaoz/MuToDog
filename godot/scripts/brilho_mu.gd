class_name BrilhoMU
# Brilho dos itens pelo nivel (+3 a +15), no jeito do cliente: material_overlay em cada
# malha da peca (scripts/brilho_item.gdshader e tinta_item.gdshader). As cores por item
# vem de dados/brilho/cores.json (ferramentas/brilho_itens.py, do MuMain).
# Por cima: o excelente (brilho_exc.gdshader, numa copia da malha, porque usa a textura
# de cada superficie) ou, se nao for excelente, o ancient (brilho_ancient.gdshader, next_pass).

const PASTA := "res://dados/brilho/"
static var _cores := {}
# cor do brilho do +7 ao +15 por item (e por malha quando o item tem mais de uma), da tabela
# EnchantEffect.txt do S21 da Webzen (ferramentas/enchant_cores.py -> dados/brilho/enchant.json).
# "grupo,numero" -> [r,g,b] (uma cor pro item) ou [[r,g,b]|null, ...] (uma por malha, null = sem
# brilho naquela malha). Fora da tabela: cai na cor do cores.json (MuMain), como antes.
static var _enchant := {}
static var _sh_brilho: Shader
static var _sh_tinta: Shader
static var _sh_exc: Shader
static var _sh_anc: Shader
static var _tex := {}


static func _carregar() -> void:
	if _sh_brilho:
		return
	_sh_brilho = load("res://scripts/brilho_item.gdshader")
	_sh_tinta = load("res://scripts/tinta_item.gdshader")
	_sh_exc = load("res://scripts/brilho_exc.gdshader")
	_sh_anc = load("res://scripts/brilho_ancient.gdshader")
	for n in ["chrome01", "chrome02", "shiny01"]:
		_tex[n] = load(PASTA + n + ".jpg")
	if FileAccess.file_exists(PASTA + "cores.json"):
		_cores = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "cores.json"))
	if FileAccess.file_exists(PASTA + "enchant.json"):
		_enchant = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "enchant.json"))


# o nivel que o item mostra (asa brilha como +0, joia como +8...)
static func nivel_visivel(chave: String, nivel: int) -> int:
	_carregar()
	# Box of Kundun +1 a +5 (14,11 nivel 8 a 12, MODEL_EVENT + 10): ItemGlow.cpp (nivel - 8) * 2 + 1
	if chave in ["14,11", "14,154"] and nivel >= 8 and nivel <= 12:
		return (nivel - 8) * 2 + 1
	var c: Array = _cores.get(chave, [])
	if c.size() > 2 and c[2] is Array:   # flecha, chave e olho do Devil Square: tabela por nivel
		return int(c[2][clampi(nivel, 0, c[2].size() - 1)])
	if c.size() > 2 and c[2] >= 0:
		return int(c[2])
	return nivel


# cor_ench: cor do EnchantEffect pra essa malha (null = usa a cor do cores.json, como antes)
static func material(chave: String, nivel: int, cor_ench: Variant = null) -> Material:
	_carregar()
	var n := nivel_visivel(chave, nivel)
	if n < 3:
		return null
	if n < 7:
		var t := ShaderMaterial.new()
		t.shader = _sh_tinta
		t.set_shader_parameter("tinta", Color(1, 0.6, 0.6) if n < 5 else Color(0.5, 0.7, 1.0))
		return t
	var c: Array = _cores.get(chave, [[1, 0.5, 0], [1, 1, 1], -1])
	var cor1: Color
	var cor2: Color
	if cor_ench is Color:
		cor1 = cor_ench
		cor2 = cor_ench.lerp(Color(1, 1, 1), 0.5)   # o realce (Chrome2 do +11+) puxa pro branco
	else:
		cor1 = Color(c[0][0], c[0][1], c[0][2])
		cor2 = Color(c[1][0], c[1][1], c[1][2])
	var m := ShaderMaterial.new()
	m.shader = _sh_brilho
	m.set_shader_parameter("cromo", _tex.chrome01)
	m.set_shader_parameter("cromo2", _tex.chrome02)
	m.set_shader_parameter("metal", _tex.shiny01)
	m.set_shader_parameter("cor", cor1)
	m.set_shader_parameter("cor2", cor2)
	m.set_shader_parameter("nivel", n)
	return m


# a entrada do EnchantEffect pra malha idx do item: "F" = fora da tabela (usa cores.json),
# null = malha sem brilho, Color = a cor dessa malha
static func _enchant_cor(chave: String, idx: int) -> Variant:
	var e: Variant = _enchant.get(chave, null)
	if e == null:
		return "F"
	var a: Array = e
	if a.size() > 0 and (a[0] is float or a[0] is int):   # uma cor pro item inteiro
		return Color(a[0], a[1], a[2])
	if idx < a.size():   # uma linha por malha
		var m: Variant = a[idx]
		return null if m == null else Color(m[0], m[1], m[2])
	for m: Variant in a:   # malha alem da tabela: a cor do item (a 1a nao-nula)
		if m != null:
			return Color(m[0], m[1], m[2])
	return null


# cor do cromo do item (a das luzes do set +10 nas maos, PartObjectColor)
static func cor(chave: String) -> Color:
	_carregar()
	var c: Array = _cores.get(chave, [[1, 0.5, 0]])
	return Color(c[0][0], c[0][1], c[0][2])


# o brilho do excelente vale pro item? (asa e capa nao: "excellent": false no MuMain)
static func excelente_brilha(chave: String) -> bool:
	_carregar()
	var c: Array = _cores.get(chave, [])
	return c.size() < 5 or int(c[4]) == 1


static func _material_ancient(chave: String) -> ShaderMaterial:
	var c: Array = _cores.get(chave, [])
	var a: Array = c[3] if c.size() > 3 else [0.1, 0.6, 1]
	var m := ShaderMaterial.new()
	m.shader = _sh_anc
	m.set_shader_parameter("cromo2", _tex.chrome02)
	m.set_shader_parameter("cor", Color(a[0], a[1], a[2]))
	return m


# poe (ou tira, nivel baixo) o brilho em todas as malhas do no; exc e anc: as camadas do
# excelente e do ancient (o excelente ganha, como no cliente)
static func aplicar(no: Node, chave: String, nivel: int, exc := false, anc := false) -> void:
	_carregar()
	exc = exc and excelente_brilha(chave)
	var lista: Array = no.find_children("*", "MeshInstance3D", true, false)
	if no is MeshInstance3D:
		lista.append(no)
	var n := nivel_visivel(chave, nivel)
	# +3 a +6 (tinta) ou fora da tabela: a mesma camada em todas as malhas, como antes
	var ench_item: bool = n >= 7 and _enchant.has(chave)
	var m_unico := material(chave, nivel) if not ench_item else null
	var idx := 0
	for mi: MeshInstance3D in lista:
		if mi.has_meta("brilho_exc"):
			continue
		var m: Material = m_unico
		if ench_item:
			var cor: Variant = _enchant_cor(chave, idx)
			if cor is Color:
				m = material(chave, nivel, cor)
			elif cor == "F":
				m = material(chave, nivel)
			else:   # malha sem brilho (0 0 0 no EnchantEffect)
				m = null
		idx += 1
		# o excelente ganha; senao, o ancient entra por cima (next_pass numa copia do material)
		if anc and not exc:
			var a := _material_ancient(chave)
			if m:
				var mc := (m as ShaderMaterial).duplicate() as ShaderMaterial
				mc.next_pass = a
				m = mc
			else:
				m = a
		mi.material_overlay = m
		_camada_exc(mi, exc)


# a copia da malha com a textura de cada superficie somada (fica do lado da original,
# no mesmo pai, mesma pele e esqueleto)
static func _camada_exc(mi: MeshInstance3D, sim: bool) -> void:
	var velha = mi.get_meta("camada_exc") if mi.has_meta("camada_exc") else null
	if velha != null and is_instance_valid(velha):
		if sim:
			return
		velha.queue_free()
	mi.remove_meta("camada_exc")
	if not sim or mi.mesh == null or mi.get_parent() == null:
		return
	var c := MeshInstance3D.new()
	c.set_meta("brilho_exc", true)
	c.mesh = mi.mesh
	c.skin = mi.skin
	c.transform = mi.transform
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in mi.mesh.get_surface_count():
		var orig := mi.mesh.surface_get_material(s) as BaseMaterial3D
		var e := ShaderMaterial.new()
		e.shader = _sh_exc
		e.set_shader_parameter("tex", orig.albedo_texture if orig else null)
		c.set_surface_override_material(s, e)
	mi.get_parent().add_child(c)
	if not mi.skeleton.is_empty():
		c.skeleton = c.get_path_to(mi.get_node(mi.skeleton))
	mi.set_meta("camada_exc", c)
