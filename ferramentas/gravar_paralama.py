"""(30/12) junta o perfil do para-lama (/tmp/paralama.json, de medir_paralama.gd) no carros.json: arcos.f[2] e arcos.t[2]."""
import json, os, re
ARQ = os.path.join(os.path.dirname(__file__), "..", "carros.json")
d = json.load(open(ARQ, encoding="utf8")); m = json.load(open("/tmp/paralama.json"))
for c in d:
    v = m.get(c["id"])
    if not v:
        continue
    print(c["id"], "soleira", v["soleira_graus"], "graus")
    for k in "ft":
        a = c["arcos"].get(k)
        if a is None or k not in v:
            continue
        a[:] = a[:2]
        lim, p, ult = a[1] - 0.13, [], a[1]
        for x in v[k]:
            if x < a[1] - 0.20:
                x = ult                      # buraco do modelo, não é lataria
            x = min(max(x, lim), a[1] + 0.01)
            ult = x
            p.append(round(x, 3))
        for i in range(1, len(p) - 1):       # um ponto só pra dentro: vão de porta, friso
            if p[i] < p[i - 1] - 0.05 and p[i] < p[i + 1] - 0.03:
                p[i] = round((p[i - 1] + p[i + 1]) / 2, 3)
        if p[0] < p[1] - 0.03:
            p[0] = p[1]
        a.append(p)
s = json.dumps(d, ensure_ascii=False, indent=1)
s = re.sub(r"\[\s*((?:-?[\d.]+(?:e-?\d+)?,\s*)*-?[\d.]+(?:e-?\d+)?)\s*\]", lambda q: "[" + re.sub(r"\s+", " ", q.group(1)) + "]", s)
open(ARQ, "w", encoding="utf8").write(s)
