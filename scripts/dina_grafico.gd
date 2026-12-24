class_name DinaGrafico
extends Control
## (24/12) tela do dinamômetro: cv (amarelo) e torque (azul) pelo giro, com a puxada anterior apagada atrás.
## A mesma tela aparece no painel do jogador e na TV do lado do carro.
const AMARELO := Color("ffd400")
const AZUL := Color("4fc3ff")
const FUNDO := Color(0.035, 0.04, 0.055)
var fonte: Font = load("res://fontes/Rajdhani-Bold.ttf")
var fonte2: Font = load("res://fontes/Rajdhani-SemiBold.ttf")
var dados: Dictionary = {}         # {"nome", "preparo", "agora": curva, "ate": giro já medido, "antes": curva ou {}, "rot_antes", "giro", "gas", "fim", "msg"}
var tv := false                    # na TV: fundo cheio e letra maior


func mostrar(d: Dictionary) -> void:
	dados = d
	queue_redraw()


func _txt(p: Vector2, s: String, tam: int, cor: Color, alinha := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0, f: Font = null) -> void:
	draw_string(f if f else fonte, p, s, alinha, larg, tam, cor)


func _escala(v: float) -> float:
	for e: float in [20, 25, 30, 40, 50, 60, 80, 100, 120, 150, 200, 250, 300, 400, 500, 600, 800, 1000, 1200]:
		if v <= e * 0.94:
			return e
	return 1500.0


func _draw() -> void:
	var W := size.x
	var H := size.y
	var u := H / 430.0                      # tudo cresce junto
	if tv:
		draw_rect(Rect2(Vector2.ZERO, size), FUNDO)
	if dados.is_empty():
		_txt(Vector2(0, H * 0.46), "DINAMÔMETRO", int(64 * u), AMARELO, HORIZONTAL_ALIGNMENT_CENTER, W)
		_txt(Vector2(0, H * 0.60), "traz o carro pro rolo", int(30 * u), Color(0.8, 0.83, 0.88), HORIZONTAL_ALIGNMENT_CENTER, W, fonte2)
		return
	var agora: Dictionary = dados["agora"]
	var antes: Dictionary = dados.get("antes", {})
	var corte: float = maxf(float(agora["corte"]), float(antes.get("corte", 0.0)))
	var topo := _escala(maxf(float(agora["cv"]), float(antes.get("cv", 0.0))))
	var topo_t := _escala(maxf(float(agora["kgfm"]), float(antes.get("kgfm", 0.0))) * 1.25)
	var r := Rect2(52 * u, 84 * u, W - 108 * u, H - 186 * u)
	var g0 := 0.0 if corte > 9000.0 else 1000.0
	var fx := func(g: float) -> float: return r.position.x + r.size.x * (g - g0) / (corte * 1.02 - g0)
	var fy := func(v: float, t: float) -> float: return r.end.y - r.size.y * v / t
	_txt(Vector2(14 * u, 30 * u), str(dados["nome"]).to_upper(), int(27 * u), Color.WHITE)
	_txt(Vector2(14 * u, 54 * u), str(dados["preparo"]), int(18 * u), AMARELO, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte2)
	# grade
	for k in 6:
		var y := r.end.y - r.size.y * k / 5.0
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.16 if k == 0 else 0.07), maxf(1.0, u))
		_txt(Vector2(0, y + 5 * u), str(roundi(topo * k / 5.0)), int(15 * u), Color(AMARELO, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, r.position.x - 8 * u, fonte2)
		_txt(Vector2(r.end.x + 8 * u, y + 5 * u), str(roundi(topo_t * k / 5.0)), int(15 * u), Color(AZUL, 0.8), HORIZONTAL_ALIGNMENT_LEFT, -1, fonte2)
	var passo := 1000.0 if corte < 9000.0 else 2000.0
	var g := g0 if g0 > 0.0 else 0.0
	while g <= corte:
		var x: float = fx.call(g)
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(1, 1, 1, 0.07), maxf(1.0, u))
		_txt(Vector2(x - 30 * u, r.end.y + 18 * u), str(int(g / 1000.0)), int(15 * u), Color(0.75, 0.78, 0.84), HORIZONTAL_ALIGNMENT_CENTER, 60 * u, fonte2)
		g += passo
	_txt(Vector2(r.position.x, r.position.y - 6 * u), "cv", int(15 * u), AMARELO)
	_txt(Vector2(r.end.x - 60 * u, r.position.y - 6 * u), "kgfm", int(15 * u), AZUL, HORIZONTAL_ALIGNMENT_RIGHT, 60 * u)
	_txt(Vector2(r.end.x - 170 * u, r.end.y + 34 * u), "giro x 1000", int(14 * u), Color(0.6, 0.63, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 170 * u, fonte2)
	# zona de corte
	var xc: float = fx.call(float(agora["corte"]))
	draw_rect(Rect2(xc, r.position.y, r.end.x - xc, r.size.y), Color(1, 0.15, 0.1, 0.18))
	if not antes.is_empty():
		_linha(antes, 1, 99999.0, topo, fx, fy, Color(1, 1, 1, 0.42), 2.0 * u, true)
		_linha(antes, 2, 99999.0, topo_t, fx, fy, Color(AZUL, 0.30), 1.6 * u, true)
	var ate: float = dados.get("ate", 0.0)
	if ate > 0.0:
		_linha(agora, 2, ate, topo_t, fx, fy, AZUL, 2.6 * u, false)
		_linha(agora, 1, ate, topo, fx, fy, AMARELO, 3.6 * u, false)
	if bool(dados.get("fim", false)):
		var p := Vector2(fx.call(float(agora["giro_cv"])), fy.call(float(agora["cv"]), topo))
		draw_circle(p, 6 * u, AMARELO)
		draw_circle(p, 3 * u, FUNDO)
	elif float(dados.get("giro", 0.0)) > 0.0:
		var x: float = fx.call(clampf(float(dados["giro"]), g0, corte))
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(1, 1, 1, 0.35), maxf(1.0, 1.5 * u))
	# números embaixo
	var y2 := H - 18 * u
	if bool(dados.get("fim", false)):
		var ganho: float = float(agora["cv"]) - float(antes.get("cv", agora["cv"]))
		_numero(Vector2(14 * u, y2), MotorDados.num(agora["cv"], 0), "cv a " + _giro(agora["giro_cv"]), AMARELO, u)
		_numero(Vector2(W * 0.36, y2), MotorDados.num(agora["kgfm"]), "kgfm a " + _giro(agora["giro_torque"]), AZUL, u)
		if not antes.is_empty():
			var bom := ganho >= 0.0
			_numero(Vector2(W * 0.70, y2), ("+" if bom else "−") + MotorDados.num(absf(ganho), 0), "cv a mais" if bom else "cv a menos", Color("7dff8a") if bom else Color("ff7a6b"), u)
	else:
		var v := MotorDados.no_giro(agora, float(dados.get("giro", 0.0))) if float(dados.get("gas", 0.0)) > 0.02 else Vector2.ZERO
		_numero(Vector2(14 * u, y2), str(int(float(dados.get("giro", 0.0)) / 10.0) * 10), "rpm", Color.WHITE, u)
		_numero(Vector2(W * 0.36, y2), MotorDados.num(v.x, 0), "cv", AMARELO, u)
		_numero(Vector2(W * 0.66, y2), MotorDados.num(v.y), "kgfm", AZUL, u)


func _giro(v: float) -> String:
	var s := str(roundi(v / 50.0) * 50)
	return s.substr(0, s.length() - 3) + "." + s.substr(s.length() - 3) if s.length() > 3 else s


func _numero(p: Vector2, n: String, rot: String, cor: Color, u: float) -> void:
	_txt(p, n, int(50 * u), cor)
	_txt(p + Vector2(fonte.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(50 * u)).x + 7 * u, 0), rot, int(18 * u), Color(0.82, 0.85, 0.9), HORIZONTAL_ALIGNMENT_LEFT, -1, fonte2)


func _linha(c: Dictionary, eixo: int, ate: float, topo: float, fx: Callable, fy: Callable, cor: Color, larg: float, pontilhada: bool) -> void:
	var pts := PackedVector2Array()
	for v: Vector3 in c["pontos"]:
		if v.x > ate:
			break
		pts.append(Vector2(fx.call(v.x), fy.call(v[eixo], topo)))
	if pts.size() < 2:
		return
	if not pontilhada:
		draw_polyline(pts, cor, larg, true)
		return
	var i := 0
	while i + 1 < pts.size():
		draw_line(pts[i], pts[i + 1], cor, larg, true)
		i += 2
