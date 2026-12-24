"""CALÇA: também alisa as pontas tortas da barra (Taubin nos pontos muito dobrados) e afasta o pano 4 mm do tênis.
PESOS DA CALÇA DO AVATAR (23/12): vários pontos da barra seguiam a perna ERRADA e viravam pontas rasgadas quando ele andava.
Cada perna da calça passa a seguir só a própria perna, e o peso é alisado entre vizinhos.
Uso: python3 ferramentas/pesos_calca.py  (regrava drops.glb e drops_danca.glb; rodar de novo não muda nada)"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_io import GLB
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../modelos/personagens/avaturn/")
def arruma(arq):
    g = GLB(D + arq); m = [x for x in g.j['meshes'] if x['name'] == 'avaturn_look_0'][0]['primitives'][0]; A = m['attributes']
    P = g.accessor(A['POSITION']); J = g.accessor(A['JOINTS_0']).astype(int); W = g.accessor(A['WEIGHTS_0']).astype(float); W /= W.sum(1, keepdims=True); F = g.accessor(m['indices']).reshape(-1, 3).astype(int)
    nd = [n for n in g.j['nodes'] if n.get('mesh') is not None and g.j['meshes'][n['mesh']]['name'] == 'avaturn_look_0'][0]; nomes = [g.j['nodes'][i]['name'] for i in g.j['skins'][nd['skin']]['joints']]; nb = len(nomes)
    _, w = np.unique(np.round(P, 5), axis=0, return_inverse=True); w = w.ravel(); n = w.max() + 1; X = np.zeros((n, 3)); X[w] = P
    B = np.zeros((n, nb)); c = np.zeros(n)
    for k in range(4): np.add.at(B, (w, J[:, k]), W[:, k])
    np.add.at(c, w, 1); B /= c[:, None]
    E = np.vstack([w[F[:, [0, 1]]], w[F[:, [1, 2]]], w[F[:, [2, 0]]]]); E = E[E[:, 0] != E[:, 1]]; E = np.unique(np.sort(E, 1), axis=0)
    baixo = X[:, 1] < .74; e = E[baixo[E].all(1)]; p = np.arange(n)          # cada perna é um tubo separado abaixo do cavalo
    while True:
        q = p.copy(); np.minimum.at(q, e[:, 0], p[e[:, 1]]); np.minimum.at(q, e[:, 1], p[e[:, 0]])
        if (q == p).all(): break
        p = q
    lado = np.zeros(n); ids, ct = np.unique(p[baixo], return_counts=True)
    for i in ids: s = baixo & (p == i); lado[s] = np.sign(X[s, 0].mean())
    print(arq, 'tubos', [(int(k), round(float(X[baixo & (p == i), 0].mean()), 2)) for i, k in zip(ids, ct) if k > 50])
    par = {i: nomes.index(s.replace('Left', 'Right') if s.startswith('Left') else s.replace('Right', 'Left')) for i, s in enumerate(nomes) if s.startswith(('Left', 'Right'))}
    tr = 0
    for i, s in enumerate(nomes):
        if i not in par: continue
        err = baixo & (lado == (-1 if s.startswith('Left') else 1)) & (B[:, i] > 0); tr += int(err.sum()); B[err, par[i]] += B[err, i]; B[err, i] = 0
    antes = np.abs(B[E[:, 0]] - B[E[:, 1]]).sum(1)[baixo[E].all(1)]; grau = np.zeros(n); np.add.at(grau, E.ravel(), 1)
    t = np.clip((.80 - X[:, 1]) / .10, 0, 1)[:, None] * .6
    for _ in range(14):
        S = np.zeros_like(B); np.add.at(S, E[:, 0], B[E[:, 1]]); np.add.at(S, E[:, 1], B[E[:, 0]]); B = B * (1 - t) + S / np.maximum(grau, 1)[:, None] * t
    dep = np.abs(B[E[:, 0]] - B[E[:, 1]]).sum(1)[baixo[E].all(1)]; print('  trocou de perna', tr, 'pontos; salto de peso (99%%/máx) %.2f/%.2f -> %.2f/%.2f' % (*np.percentile(antes, [99, 100]), *np.percentile(dep, [99, 100])))
    # pontas: normal do ponto muito diferente das faces em volta = dobra quebrada
    if not g.j.get('extras', {}).get('calca_lisa'):
        Fw = w[F]; Y = X.copy(); perna = (X[:, 1] < .66) & np.isin(p, [i for i, k in zip(ids, ct) if k > 600]); fo = X[:, 1] < .27
        def nf(Y): a = np.cross(Y[Fw[:, 1]] - Y[Fw[:, 0]], Y[Fw[:, 2]] - Y[Fw[:, 0]]); return a
        def nv(Y):
            a = nf(Y); N = np.zeros_like(Y)
            for k in range(3): np.add.at(N, Fw[:, k], a)
            return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)
        a = nf(Y); a /= np.maximum(np.linalg.norm(a, axis=1, keepdims=True), 1e-12); N = nv(Y); q = np.zeros(n); c2 = np.zeros(n)
        for k in range(3): np.add.at(q, Fw[:, k], (a * N[Fw[:, k]]).sum(1)); np.add.at(c2, Fw[:, k], 1)
        q = q / np.maximum(c2, 1); ruim = np.clip((.86 - q) / .30, 0, 1) * perna
        for _ in range(3):
            r2 = np.zeros(n); np.maximum.at(r2, E[:, 0], ruim[E[:, 1]]); np.maximum.at(r2, E[:, 1], ruim[E[:, 0]]); ruim = np.maximum(ruim, r2 * .7) * perna
        for it in range(40):
            for lam in (.55, -.52):
                S = np.zeros_like(Y); np.add.at(S, E[:, 0], Y[E[:, 1]]); np.add.at(S, E[:, 1], Y[E[:, 0]]); Y += (S / np.maximum(grau, 1)[:, None] - Y) * (lam * ruim)[:, None]
        # o pano não pode entrar no tênis: empurra pra fora do cano, por ângulo e altura em volta da canela
        tm = [x for x in g.j['meshes'] if x['name'] == 'avaturn_look_1'][0]['primitives'][0]['attributes']['POSITION']; T = g.accessor(tm).astype(float)
        for sd in (-1, 1):
            t = T[T[:, 0] * sd > 0]; cano = t[t[:, 1] > t[:, 1].max() - .05]; cx = cano[:, [0, 2]].mean(0); v = np.where(perna & (lado == sd) & (Y[:, 1] < t[:, 1].max() + .03))[0]
            for rep in range(2):
                d = Y[v][:, [0, 2]] - cx; r = np.linalg.norm(d, axis=1); an = np.arctan2(d[:, 1], d[:, 0]); dt = t[:, [0, 2]] - cx; rt = np.linalg.norm(dt, axis=1); at = np.arctan2(dt[:, 1], dt[:, 0])
                dif = np.abs((an[:, None] - at[None] + np.pi) % (2 * np.pi) - np.pi); ok = (dif < .22) & (np.abs(t[None, :, 1] - Y[v][:, 1:2]) < .022); alvo = np.where(ok, rt[None], 0).max(1) + .013
                emp = np.clip(alvo - r, 0, .05); emp[alvo < .02] = 0; Y[v[:, None], [0, 2]] += d / np.maximum(r, 1e-6)[:, None] * emp[:, None]
            print('  empurrou do tênis', int((emp > 0).sum()), 'pontos')
        N = nv(Y)
        print('  pontos tortos', int((ruim > .3).sum()), 'andou no máximo %.1f cm' % (np.linalg.norm(Y - X, axis=1).max() * 100))
        P0 = g.accessor(A['NORMAL']).copy(); mx = np.where(perna)[0]; sel = np.isin(w, mx); sg = np.sign((P0[sel] * N[w[sel]]).sum(1)); P0[sel] = N[w[sel]] * np.where(sg == 0, 1, np.sign(np.median(sg) or 1))[:, None]
        for nome, arr in (('POSITION', Y[w].astype(np.float32)), ('NORMAL', P0.astype(np.float32))):
            d = {"bufferView": g.add_view(np.ascontiguousarray(arr).tobytes(), 34962), "componentType": 5126, "count": len(arr), "type": "VEC3"}
            if nome == 'POSITION': d['min'] = arr.min(0).tolist(); d['max'] = arr.max(0).tolist()
            g.j['accessors'].append(d); A[nome] = len(g.j['accessors']) - 1
        g.j.setdefault('extras', {})['calca_lisa'] = 1
    k4 = np.argsort(-B, 1)[:, :4]; w4 = np.take_along_axis(B, k4, 1); w4 /= w4.sum(1, keepdims=True); mud = (X[:, 1] < .82)[w]
    J2 = np.where(mud[:, None], k4[w], J); W2 = np.where(mud[:, None], w4[w], W); aj, aw = g.j['accessors'][A['JOINTS_0']], g.j['accessors'][A['WEIGHTS_0']]
    for nome, arr, ac in (('JOINTS_0', J2.astype(np.uint8 if nb < 256 else np.uint16), 5121 if nb < 256 else 5123), ('WEIGHTS_0', W2.astype(np.float32), 5126)):
        arr = np.ascontiguousarray(arr); g.j['accessors'].append({"bufferView": g.add_view(arr.tobytes(), 34962), "componentType": ac, "count": len(arr), "type": "VEC4"}); A[nome] = len(g.j['accessors']) - 1
    g.salvar(D + arq)
for a in ('drops.glb', 'drops_danca.glb'): arruma(a)
