extends SceneTree
# Peso do Death Stab (43) sem tela: solta 3 golpes seguidos (um a cada 0,8 s, como o DK batendo) e mede, por quadro,
# quantas fitas estao vivas e o tempo de _process do quadro (Performance TIME_PROCESS). $G --headless --path . -s testes/perf_estocada.gd [-- 43]
func _initialize() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	current_scene = raiz
	var n := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 43
	var quem := Node3D.new()
	raiz.add_child(quem)
	var alvo := Node3D.new()
	raiz.add_child(alvo)
	alvo.position = Vector3(0, 0, 3)
	await process_frame
	await process_frame
	var max_fitas := 0
	var soma_us := 0
	var quadros := 0
	var pico_us := 0
	for q in 240:   # 4 s a 60 qps
		if q % 48 == 0 and q < 144:
			EfeitoSkill.criar(raiz, n, quem, alvo)
		await process_frame
		var us := int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0)
		var fitas := 0
		for e in raiz.get_children():
			if e is EfeitoMU:
				fitas += e.pecas.filter(func(p): return p.has("fita")).size()
		max_fitas = maxi(max_fitas, fitas)
		soma_us += us
		pico_us = maxi(pico_us, us)
		quadros += 1
	printerr("TESTE skill %d: fitas vivas no pico %d, efeitos %.2f ms por quadro (media), pico %.2f ms" % [n, max_fitas, soma_us / 1000.0 / quadros, pico_us / 1000.0])
	quit()
