extends RefCounted
## (31/12) estabilidade em alta velocidade, numa pista lisa e enorme. DROPS_TESTE=estrada (rodar com --fixed-fps 60, senão demora)
## Manobras no teclado de verdade (volante todo ou nada): ultrapassagem, curva longa, zigue-zague, susto (vira tudo e solta), freada e tirada de pé no meio da curva.
## DROPS_SO=saveirog5,rs6 escolhe os carros. "torto" = quanto o carro anda de lado (graus). Passou de 35 = rodou.
const ALTO := 420.0
var m: Node
var n := 0
var fila := []
var i := -1
var k := 0
var r := {}
var yaw_ant := 0.0
var carro_id := ""
var falhas := 0

func _init(main: Node) -> void:
	m = main
	var ids := OS.get_environment("DROPS_SO").split(",") if OS.has_environment("DROPS_SO") else PackedStringArray(["saveirog5:0", "saveirog5:3", "chevette:0", "rs6:3", "f150:0", "uno:0"])
	for a in ids:
		var p := a.split(":")
		for kmh in [60, 100, 140, 180]:
			for man in ["passa", "curva", "zig", "susto", "freia", "solta"]:
				fila.append([p[0], int(p[1]) if p.size() > 1 else 0, kmh, man])
	var chao := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(6000, 2, 6000)
	c.shape = b
	chao.add_child(c)
	main.add_child(chao)
	chao.global_position = Vector3(700, ALTO - 1.0, 570)

## volante de cada manobra (t em segundos desde que começou)
func _volante(man: String, t: float) -> float:
	match man:
		"passa": return 1.0 if t < 0.45 else (0.0 if t < 0.85 else (-1.0 if t < 1.3 else 0.0))
		"curva": return 1.0 if t < 4.0 else 0.0
		"zig": return 0.0 if t > 3.2 else (1.0 if fmod(t, 0.8) < 0.4 else -1.0)
		"freia", "solta": return 1.0 if t < 2.0 else 0.0
		"susto": return 1.0 if t < 0.8 else 0.0
	return 0.0

func passo() -> void:
	n += 1
	if n == 3: m.intro = 0.0
	if n < 30: return
	if i < 0 or k > 420:
		i += 1
		k = 0
		if i >= fila.size():
			print("es FIM falhas %d de %d" % [falhas, fila.size()])
			m.get_tree().quit()
			return
	var f: Array = fila[i]
	if k == 0:
		var quem := "%s:%d" % [f[0], f[1]]
		if quem != carro_id:
			carro_id = quem
			Dados.idx = Dados.indice_de(f[0])
			Dados.mudar("motor", f[1])
			m._criar_carro(Vector3(700, ALTO + 0.3, 570), 0.0)
		m.pe = false
		m.carro.global_transform = Transform3D(Basis.IDENTITY, Vector3(700, ALTO + 0.25, 570))
		m.carro.linear_velocity = Vector3.ZERO; m.carro.angular_velocity = Vector3.ZERO
		m._vira_teste = 0.0; m._acel_teste = 0.0
		r = {"torto": 0.0, "giro": 0.0, "lat": 0.0, "la": 0.0, "nl": 0, "x0": 0.0, "vmin": 999.0}
	k += 1
	var c: VehicleBody3D = m.carro
	if k == 40:
		c.linear_velocity = Vector3(0, 0, f[2] / 3.6)
	if k > 40: m._acel_teste = 1.0
	if k > 40 and f[3] in ["freia", "solta"] and k >= 100: m._acel_teste = 0.0
	if f[3] == "freia" and k == 100: Input.action_press("frear")
	if k == 200 or k == 1: Input.action_release("frear")
	if k < 70: return
	if k == 70:
		r["x0"] = c.global_position.x
		r["v0"] = c.linear_velocity.length() * 3.6
	var t := (k - 70) / 60.0
	m._vira_teste = _volante(f[3], t)
	var v := Vector3(c.linear_velocity.x, 0, c.linear_velocity.z)
	var fr := c.global_basis.z
	var torto := rad_to_deg(absf(Vector2(fr.x, fr.z).angle_to(Vector2(v.x, v.z)))) if v.length() > 3.0 else 0.0
	r["torto"] = maxf(r["torto"], torto)
	r["vmin"] = minf(r["vmin"], v.length() * 3.6)
	r["tomba"] = maxf(r.get("tomba", 0.0), rad_to_deg(acos(clampf(c.global_basis.y.y, -1, 1))))
	if f[3] == "curva" and t > 1.5 and t < 4.0:
		r["la"] += absf(c.angular_velocity.y) * v.length(); r["nl"] += 1
	if t >= 4.0 and not r.has("fim"):
		r["fim"] = rad_to_deg(c.global_basis.get_euler().y)
		r["lado"] = c.global_position.x - r["x0"]
		r["v1"] = v.length() * 3.6
	if k == 420:
		var rodou: bool = r["torto"] > 35.0
		falhas += int(rodou)
		var g: float = r["la"] / maxf(1, r["nl"]) / 9.8
		print("es %-13s %3d km/h %-6s %s torto %5.1f° | rumo no fim %6.1f° | foi pro lado %6.1f m | %d->%d km/h (mín %d) | tombou %.0f°%s" % [carro_id, f[2], f[3], "RODOU" if rodou else "ok   ", r["torto"], r["fim"], r["lado"], r["v0"], r["v1"], r["vmin"], r["tomba"],
			(" | curva %.2f g, raio %d m" % [g, pow(r["v1"] / 3.6, 2) / maxf(0.1, g * 9.8)]) if f[3] == "curva" else ""])
