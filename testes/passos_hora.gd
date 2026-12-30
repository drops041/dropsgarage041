extends RefCounted
## (30/12) troca tarde -> noite -> noite molhada -> tarde no meio do jogo andando: nada pode quebrar e tudo tem que voltar
var m: Node
var t := 0
var antes := {}
func _init(main: Node) -> void:
	m = main
func _foto() -> Dictionary:
	var e: Environment = m.ambiente
	return {"amb": e.ambient_light_energy, "cor": e.ambient_light_color, "nevoa": e.fog_density, "sol": m.sol_luz.light_energy, "solcor": m.sol_luz.light_color, "ceu": e.sky, "contraste": e.adjustment_contrast, "glow": e.glow_intensity}
func passo() -> void:
	t += 1
	if t == 60:      # o jogo abre na noite molhada: o teste começa da tarde
		print("abriu em ", Dados.hora)
		Dados.hora = "tarde"
		m.aplicar_graficos()
	if t == 120:
		antes = _foto()
	if t in [150, 400, 650, 900, 1000, 1100, 1200]:
		Hora.proxima()
		m.aplicar_graficos()
	if t in [300, 550, 800]:
		var ps: Node = m.mapa.get_node_or_null("PostesNoite")
		var ac := 0
		if ps:
			for l in ps.luzes:
				ac += 1 if l.visible else 0
		print("hora ", Dados.hora, " postes ", ps != null, " lampadas ", ps.lampadas.size() if ps else 0, " acesas ", ac, " farol ", m.visual.luzes.farol if m.visual.luzes else "-",
			" brilho transito ", m.role.transito.filter(func(q): return q.cv.has_node("BrilhoNoite")).size(), "/", m.role.transito.size(), " sol ", m.sol_luz.light_energy, " expo ", m.ambiente.tonemap_exposure)
	if t == 850:
		var d := _foto()
		var ok := true
		for k in antes:
			if str(antes[k]) != str(d[k]):
				ok = false
				print("NAO VOLTOU ", k, " ", antes[k], " -> ", d[k])
		print("voltou pra tarde igual: ", ok)
	if t == 1300:
		print("hora final ", Dados.hora, " fim")
		m.get_tree().quit()
