class_name MotorDados
## (24/12) FICHA DO MOTOR de cada carro (carros.json, "motor") e a curva de potência em cada preparação. É daqui que o
## dinamômetro tira o gráfico, e a força do carro na rua usa a mesma preparação (Dados.MOTOR), então o número é de verdade.
const PADRAO := {"cv": 104.0, "kgfm": 15.6, "giro_cv": 5250.0, "giro_torque": 2500.0, "corte": 6300.0, "tipo": "aspirado", "peso": 1050.0}
const CV_POR_KGFM := 716.2      # cv = kgfm x giro / 716,2
const PASSO := 50.0
static var _guarda := {}


static func ficha(d: Dictionary) -> Dictionary:
	var f := PADRAO.duplicate()
	f.merge(d.get("motor", {}), true)
	return f


static func eletrico(d: Dictionary) -> bool:
	return str(ficha(d)["tipo"]) == "eletrico"


## (31/12) o carro anda com turbina? De fábrica (turbo e diesel) ou com o Estágio 3. Elétrico nunca
static func tem_turbina(d: Dictionary, nivel: int) -> bool:
	var tipo := str(ficha(d)["tipo"])
	return tipo in ["turbo", "diesel"] or (tipo == "aspirado" and nivel >= 3)


## (31/12) que roda puxa o carro: "T" traseira, "D" dianteira, "4" as quatro. É a que fumaça no burnout (scripts/burnout.gd)
const TRACAO := {"T": ["fusca", "chevette", "opala", "monaro", "e36", "bmw", "s10", "f150", "ranger", "hilux", "fortuner", "id4"],
	"4": ["rs6", "tiguan", "santacruz", "lexusnx"]}
static func tracao(d: Dictionary) -> String:
	for k in TRACAO:
		if str(d.get("id", "")) in TRACAO[k]:
			return k
	return "D"


## quanto custa ir de uma preparação pra outra (pular direto pra turbina leva junto o que vem antes)
static func preco(de: int, ate: int) -> int:
	var t := 0
	for k in range(de + 1, ate + 1):
		t += int(Dados.MOTOR[k][1])
	return t


## nome da preparação: [título, o que troca] (o elétrico não tem comando nem turbina)
static func nome(d: Dictionary, nivel: int) -> Array:
	if nivel <= 0:
		return ["ORIGINAL", "como saiu da fábrica"]
	if eletrico(d):
		return [["ESTÁGIO 1", "remap da central"], ["ESTÁGIO 2", "inversor de corrente"], ["ESTÁGIO 3", "motor e bateria de pista"]][nivel - 1]
	if str(ficha(d)["tipo"]) in ["turbo", "diesel"]:
		return [["ESTÁGIO 1", "filtro, escape e remap"], ["ESTÁGIO 2", "intercooler e bicos"], ["ESTÁGIO 3", "turbina maior"]][nivel - 1]
	return [["ESTÁGIO 1", "filtro, escape e remap"], ["ESTÁGIO 2", "comando e cabeçote"], ["ESTÁGIO 3", "turbo"]][nivel - 1]


## {"pontos": [Vector3(giro, cv, kgfm)...], "cv", "giro_cv", "kgfm", "giro_torque", "corte"}
static func curva(d: Dictionary, nivel: int) -> Dictionary:
	nivel = clampi(nivel, 0, Dados.MOTOR.size() - 1)
	var chave := str(d.get("id", "")) + str(nivel)
	if _guarda.has(chave):
		return _guarda[chave]
	var f := ficha(d)
	var tipo := str(f["tipo"])
	var cv := float(f["cv"]) * float(Dados.MOTOR[nivel][2])      # mesma força que o carro ganha na rua
	var kg := float(f["kgfm"])
	var gc := float(f["giro_cv"])
	var gt := float(f["giro_torque"])
	var corte := float(f["corte"])
	var sobra := tipo != "aspirado"                              # turbo: patamar de torque e depois potência constante
	match nivel:
		1: kg *= 1.09
		2:
			kg *= 1.16
			if tipo == "aspirado":                                # comando bravo: anda mais em cima e perde um pouco embaixo
				gt += 500.0
				gc += 350.0
				corte += 300.0
		3:
			kg *= 1.42 if sobra else 1.5
			if tipo == "aspirado":
				gt = maxf(3000.0, gt)                             # a turbina demora um pouco pra encher
				sobra = true
			elif tipo != "eletrico":
				gt += 500.0
	var t_cv := cv * CV_POR_KGFM / gc
	kg = maxf(kg, t_cv * 1.02)
	var crus: Array[Vector3] = []
	var pico := 0.0
	var g := 1000.0 if tipo != "eletrico" else 0.0
	while g <= corte + 0.1:
		var t := 0.0
		if sobra:
			var enche := 1.0 if gt <= 0.0 else smoothstep(minf(700.0, gt * 0.4), gt, g)
			var base := lerpf(0.52 if nivel == 3 and tipo == "aspirado" else 0.6, 1.0, enche) * kg
			var teto := cv * CV_POR_KGFM / maxf(g, 1.0)           # limite de potência
			if g > gc:
				teto *= 1.0 - 0.22 * pow((g - gc) / maxf(corte - gc, 1.0), 1.6) * (0.4 if tipo == "eletrico" else 1.0)
			t = pow(pow(base, -10.0) + pow(teto, -10.0), -0.1)    # mínimo dos dois, com a quina arredondada
		elif g <= gt:
			var x := (g - 1000.0) / maxf(gt - 1000.0, 1.0)
			t = kg * (1.0 - (0.24 if nivel < 2 else 0.30) * pow(1.0 - x, 1.8))
		else:
			# do pico de torque até o de potência a curva desce e chega lá com a inclinação em que o cv para de subir
			var x := (g - gt) / (gc - gt)
			if x <= 1.0:
				var m1 := -t_cv / gc * (gc - gt)
				t = (2.0 * x * x * x - 3.0 * x * x + 1.0) * kg + (-2.0 * x * x * x + 3.0 * x * x) * t_cv + (x * x * x - x * x) * m1
			else:
				var y := (g - gc) / maxf(corte - gc, 1.0)
				t = t_cv * (1.0 - (corte - gc) / gc * y - 0.10 * y * y)
		var p := t * g / CV_POR_KGFM
		pico = maxf(pico, p)
		crus.append(Vector3(g, p, t))
		g += PASSO * (1.0 if tipo != "eletrico" else 2.0)
	var o := {"pontos": [], "cv": 0.0, "giro_cv": 0.0, "kgfm": 0.0, "giro_torque": 0.0, "corte": corte}
	for v in crus:
		var w := Vector3(v.x, v.y * cv / pico, v.z * cv / pico)
		o["pontos"].append(w)
		if w.y > float(o["cv"]) + 0.001:
			o["cv"] = w.y
			o["giro_cv"] = w.x
		if w.z > float(o["kgfm"]) + 0.02:
			o["kgfm"] = w.z
			o["giro_torque"] = w.x
	_guarda[chave] = o
	return o


## cv e kgfm num giro qualquer
static func no_giro(c: Dictionary, giro: float) -> Vector2:
	var p: Array = c["pontos"]
	if giro <= (p[0] as Vector3).x:
		return Vector2((p[0] as Vector3).y, (p[0] as Vector3).z) * clampf(giro / maxf((p[0] as Vector3).x, 1.0), 0.0, 1.0)
	var passo: float = (p[1] as Vector3).x - (p[0] as Vector3).x
	var k: float = (giro - (p[0] as Vector3).x) / passo
	var i := clampi(int(k), 0, p.size() - 2)
	var a: Vector3 = p[i]
	var b: Vector3 = p[i + 1]
	var v := a.lerp(b, clampf(k - i, 0.0, 1.0))
	return Vector2(v.y, v.z)


## 104,0 (vírgula, como a gente escreve)
static func num(v: float, casas := 1) -> String:
	return (("%." + str(casas) + "f") % v).replace(".", ",")
