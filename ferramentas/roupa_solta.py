"""Solta a roupa do protagonista do corpo (18/12).

A roupa do modelo é uma cópia da pele: marca peito, músculo e até o volume entre as pernas
("parece pelado pintado"). Aqui, em cada peça de roupa (pose de ligação, pesos dos ossos iguais):
  1. alisa a malha (Taubin: alisa sem encolher) -> some o desenho dos músculos;
  2. camiseta/regata: do peito pra baixo o pano cai reto (não entra na barriga nem na cintura);
  3. bermuda/calça: cada perna vira um tubo mais largo (pano solto), virilha lisa;
  4. afasta um pouco do corpo (folga) e refaz as normais.
Uso: python3 ferramentas/roupa_solta.py modelos/personagens/protagonista.glb [saida.glb]
"""
import sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glb_io import GLB, normais_lisas

PECAS = {
    "roupa_camiseta": {"tipo": "cima", "folga": 0.011, "alisar": 40},
    "roupa_regata": {"tipo": "cima", "folga": 0.010, "alisar": 40},
    "roupa_bermuda": {"tipo": "baixo", "folga": 0.012, "alisar": 45},
    "roupa_calca": {"tipo": "baixo", "folga": 0.009, "alisar": 35},
}


def vizinhos(grupo, tri, ng):
    ar = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    ar = grupo[ar]
    ar = ar[ar[:, 0] != ar[:, 1]]
    ar = np.sort(ar, axis=1)
    und, cont = np.unique(ar, axis=0, return_counts=True)
    borda = np.zeros(ng, bool)
    borda[und[cont == 1].ravel()] = True
    viz = [[] for _ in range(ng)]
    for a, b in und:
        viz[a].append(b)
        viz[b].append(a)
    return viz, borda, und


def taubin(Q, und, borda, it, lam=0.5, mu=-0.53):
    ng = len(Q)
    a, b = und[:, 0], und[:, 1]
    # borda (bainha, gola, manga): alisa só com as vizinhas da borda, pra não fechar o buraco
    so_borda = borda[a] == borda[b]
    peso = np.where(borda[a] & ~borda[b], 0.0, 1.0)
    pa = np.where(so_borda | ~borda[a], 1.0, 0.0)
    pb = np.where(so_borda | ~borda[b], 1.0, 0.0)
    for k in range(it * 2):
        f = lam if k % 2 == 0 else mu
        soma = np.zeros_like(Q)
        n = np.zeros(ng)
        np.add.at(soma, a, Q[b] * pa[:, None])
        np.add.at(n, a, pa)
        np.add.at(soma, b, Q[a] * pb[:, None])
        np.add.at(n, b, pb)
        ok = n > 0
        media = soma[ok] / n[ok, None]
        Q[ok] += f * (media - Q[ok])
    return Q


def cair_reto(Q, peito_y=(1.24, 1.40), x_tronco=0.20):
    """camiseta: do peito pra baixo cada 'fatia de ângulo' do tronco fica pelo menos do tamanho do peito"""
    tronco = (np.abs(Q[:, 0]) < x_tronco) & (Q[:, 1] < peito_y[1])
    cz = np.median(Q[tronco, 2])
    ang = np.arctan2(Q[:, 0], Q[:, 2] - cz)
    r = np.hypot(Q[:, 0], Q[:, 2] - cz)
    nb = 36
    bin_ = ((ang + np.pi) / (2 * np.pi) * nb).astype(int) % nb
    peito = tronco & (Q[:, 1] >= peito_y[0])
    rp = np.zeros(nb)
    for i in range(nb):
        s = peito & (bin_ == i)
        rp[i] = np.percentile(r[s], 90) if s.sum() > 3 else 0
    # suaviza entre ângulos vizinhos
    rp = (np.roll(rp, 1) + 2 * rp + np.roll(rp, -1)) / 4
    abaixo = tronco & (Q[:, 1] < peito_y[0] + 0.06)
    y0, y1 = peito_y[0] + 0.06, Q[tronco, 1].min()
    t = np.clip((y0 - Q[:, 1]) / max(y0 - y1, 1e-6), 0, 1)
    alvo = rp[bin_] * (1.0 - 0.05 * t)               # afunila só um tiquinho até a bainha
    # transição: logo abaixo do peito mistura devagar
    mist = np.clip((y0 - Q[:, 1]) / 0.08, 0, 1)
    novo_r = np.where(abaixo & (alvo > r), r + (alvo - r) * mist, r)
    k = novo_r / np.maximum(r, 1e-9)
    Q[:, 0] = np.where(abaixo, Q[:, 0] * k, Q[:, 0])
    Q[:, 2] = np.where(abaixo, cz + (Q[:, 2] - cz) * k, Q[:, 2])
    return Q


def pernas_soltas(Q, y_virilha):
    """bermuda/calça: em cada altura, a perna vira um tubo quase redondo do tamanho da parte mais larga"""
    for lado in (-1, 1):
        perna = (np.sign(Q[:, 0]) == lado) & (Q[:, 1] < y_virilha)
        if perna.sum() < 10:
            continue
        ys = Q[perna, 1]
        fatias = np.linspace(ys.min(), y_virilha, 14)
        for y0, y1 in zip(fatias[:-1], fatias[1:]):
            s = perna & (Q[:, 1] >= y0 - 0.02) & (Q[:, 1] < y1 + 0.02)
            if s.sum() < 6:
                continue
            c = Q[s][:, [0, 2]].mean(0)
            d = Q[s][:, [0, 2]] - c
            r = np.hypot(d[:, 0], d[:, 1])
            alvo = np.percentile(r, 80) * 1.02
            nr = np.maximum(r, r + (alvo - r) * 0.5)
            k = nr / np.maximum(r, 1e-9)
            sel = np.where(s)[0]
            dentro = (Q[sel, 1] >= y0) & (Q[sel, 1] < y1)
            sel, k, d = sel[dentro], k[dentro], d[dentro]
            Q[sel, 0] = c[0] + d[:, 0] * k
            Q[sel, 2] = c[1] + d[:, 1] * k
    return Q


def processar(g, no_nome, cfg):
    j = g.j
    no = next(n for n in j["nodes"] if n.get("name") == no_nome)
    prim = j["meshes"][no["mesh"]]["primitives"][0]
    ai = prim["attributes"]["POSITION"]
    P = g.accessor(ai).astype(np.float64)
    idx = g.accessor(prim["indices"]).ravel().astype(np.int64)
    tri = idx.reshape(-1, 3)
    chave = np.round(P * 1e5).astype(np.int64)
    _, primeiro, grupo = np.unique(chave, axis=0, return_index=True, return_inverse=True)
    grupo = grupo.ravel()
    Q = P[primeiro].copy()
    viz, borda, und = vizinhos(grupo, tri, len(Q))
    Q = taubin(Q, und, borda, cfg["alisar"])
    if cfg["tipo"] == "cima":
        Q = cair_reto(Q)
    else:
        y_vir = np.percentile(Q[:, 1], 62)            # altura da virilha (as pernas são a parte de baixo)
        Q = pernas_soltas(Q, y_vir)
    Q = taubin(Q, und, borda, 6)                      # junta as emendas das mudanças acima
    # folga: afasta do corpo pela normal
    Pn = Q[grupo]
    N = normais_lisas(Pn, idx)
    Ng = np.zeros_like(Q)
    np.add.at(Ng, grupo, N)
    Ng /= np.maximum(np.linalg.norm(Ng, axis=1, keepdims=True), 1e-9)
    Q += Ng * cfg["folga"]
    novo = Q[grupo].astype(np.float32)
    N2 = normais_lisas(novo, idx).astype(np.float32)
    a = j["accessors"][ai]
    g.extra_views[a["bufferView"]] = np.ascontiguousarray(novo).tobytes()
    a["byteOffset"] = 0
    a["min"] = novo.min(0).tolist()
    a["max"] = novo.max(0).tolist()
    j["bufferViews"][a["bufferView"]].pop("byteStride", None)
    an = j["accessors"][prim["attributes"]["NORMAL"]]
    g.extra_views[an["bufferView"]] = np.ascontiguousarray(N2).tobytes()
    an["byteOffset"] = 0
    j["bufferViews"][an["bufferView"]].pop("byteStride", None)
    mov = np.linalg.norm(novo - P, axis=1)
    print("%s: %d vértices, mexeu média %.1f mm, máx %.1f mm" % (no_nome, len(P), mov.mean() * 1000, mov.max() * 1000))


def main():
    ent = sys.argv[1]
    sai = sys.argv[2] if len(sys.argv) > 2 else ent
    g = GLB(ent)
    # cada view tem que ser só desse atributo (senão trocar os bytes estraga outro)
    usadas = {}
    for a in g.j["accessors"]:
        if "bufferView" in a:
            usadas[a["bufferView"]] = usadas.get(a["bufferView"], 0) + 1
    for nome, cfg in PECAS.items():
        no = next((n for n in g.j["nodes"] if n.get("name") == nome), None)
        if no is None:
            continue
        prim = g.j["meshes"][no["mesh"]]["primitives"][0]
        for at in ("POSITION", "NORMAL"):
            vi = g.j["accessors"][prim["attributes"][at]]["bufferView"]
            assert usadas[vi] == 1, "view compartilhada em %s %s" % (nome, at)
        processar(g, nome, cfg)
    g.salvar(sai)


if __name__ == "__main__":
    main()
