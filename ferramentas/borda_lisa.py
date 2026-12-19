"""(18/12 noite) BORDA LISA NOS AROS — o extrair_roda.py separou a borda (LIP, cromada no jogo) do miolo (RIM,
da cor da roda) triângulo por triângulo, pelo centro do triângulo (raio > 0,84 e na frente). Triângulo grande que
cruzava esse círculo ia inteiro pra um lado: a divisa ficava em dentes (pontas brancas entrando na borda cromada).
Aqui os triângulos de RIM/LIP que cruzam o círculo são divididos até ficarem pequenos e classificados de novo:
a divisa vira um círculo liso.
Uso: python3 ferramentas/borda_lisa.py modelos/rodas/dj76.glb [...]   (--r 0.86 --x 0.36 pros importados de .obj)
"""
import sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from glb_io import GLB

EPS = 0.015   # tamanho máximo do lado perto da divisa (raio da roda = 1)


def dividir(V, N, U, r0, x0=None):
    """V,N,U: (n,3,k). Divide pelo lado maior quem cruza o círculo r0 e ainda é grande. Devolve listas novas."""
    prontos_V, prontos_N, prontos_U = [], [], []
    for _ in range(14):
        r = np.hypot(V[:, :, 1], V[:, :, 2])
        cruza = (r.min(1) < r0) & (r.max(1) > r0)
        if x0 is not None:   # divisa borda | tambor (plano x = x0, só lá fora)
            nx = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])
            nx = np.abs(nx[:, 0]) / np.maximum(np.linalg.norm(nx, axis=1), 1e-12)
            # só face virada pra frente/trás (a parede do tambor fica escondida atrás do pneu)
            cruza |= (V[:, :, 0].min(1) < x0) & (V[:, :, 0].max(1) > x0) & (r.max(1) > r0) & (nx > 0.5)
        lados = np.stack([np.linalg.norm(V[:, (i + 1) % 3] - V[:, i], axis=1) for i in range(3)], 1)
        grande = lados.max(1) > EPS
        div = cruza & grande
        prontos_V.append(V[~div]); prontos_N.append(N[~div]); prontos_U.append(U[~div])
        if not div.any():
            break
        V, N, U, L = V[div], N[div], U[div], lados[div]
        k = L.argmax(1)                       # lado maior: vértices k e k+1
        idx = np.arange(len(V))
        a, b, c = k, (k + 1) % 3, (k + 2) % 3

        def corta(A):
            pa, pb, pc = A[idx, a], A[idx, b], A[idx, c]
            m = (pa + pb) / 2
            t1 = np.stack([pa, m, pc], 1)
            t2 = np.stack([m, pb, pc], 1)
            return np.concatenate([t1, t2])
        V, N, U = corta(V), corta(N), corta(U)
        N = N / np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
    else:
        prontos_V.append(V); prontos_N.append(N); prontos_U.append(U)
    return np.concatenate(prontos_V), np.concatenate(prontos_N), np.concatenate(prontos_U)


def processar(arq, r0, x0):
    g = GLB(arq)
    j = g.j
    nome_mat = {i: m.get("name", "") for i, m in enumerate(j["materials"])}
    prims = {}
    mundo = {}                    # material -> matriz do nó (com os pais): o raio 1 é no espaço da roda montada
    for pr in g.primitivas():     # (cada material pode estar num nó próprio, dentro de um nó pai com escala)
        nm = nome_mat.get(pr["mat"])
        if nm not in prims:
            prims[nm] = pr["prim"]
            mundo[nm] = pr["W"]
    if "RIM" not in prims:
        print(arq, "sem RIM")
        return
    # (também o tambor: em aro côncavo a divisa com dente fica entre o raio e o tambor, atrás da frente)
    grupos = [k for k in ("RIM", "LIP", "BARREL") if k in prims]
    tem_uv = all("TEXCOORD_0" in prims[k]["attributes"] for k in grupos)
    pedacos = []
    for k in grupos:
        p = prims[k]
        W = mundo[k]
        P = g.accessor(p["attributes"]["POSITION"]).astype(np.float64) @ W[:3, :3].T + W[:3, 3]
        N = g.accessor(p["attributes"]["NORMAL"]).astype(np.float64) @ np.linalg.inv(W[:3, :3]) if "NORMAL" in p["attributes"] else np.zeros_like(P)
        U = g.accessor(p["attributes"]["TEXCOORD_0"]).astype(np.float64) if tem_uv else np.zeros((len(P), 2))
        I = g.accessor(p["indices"]).ravel().astype(np.int64).reshape(-1, 3)
        pedacos.append((P[I], N[I], U[I]))
    V = np.concatenate([q[0] for q in pedacos])
    N = np.concatenate([q[1] for q in pedacos])
    U = np.concatenate([q[2] for q in pedacos])
    antes = len(V)
    V, N, U = dividir(V, N, U, r0, x0)
    cen = V.mean(1)
    fora = np.hypot(cen[:, 1], cen[:, 2]) > r0
    frente = cen[:, 0] > x0
    classes = {"RIM": ~fora, "LIP": fora & frente, "BARREL": fora & ~frente}
    if "LIP" not in prims:
        classes["BARREL"] = fora
        classes.pop("LIP")
    if "BARREL" not in prims:
        classes["LIP"] = fora
        classes.pop("BARREL")
    for k, m in classes.items():
        p = prims[k]
        if not m.any():
            m = np.zeros(len(V), bool)
            m[0] = True     # nunca deixa vazio (o glb precisa de pelo menos um triângulo)
        Vk, Nk, Uk = V[m].reshape(-1, 3), N[m].reshape(-1, 3), U[m].reshape(-1, 2)
        W = mundo[k]                                   # volta pro espaço do nó
        Vk = (Vk - W[:3, 3]) @ np.linalg.inv(W[:3, :3]).T
        Nk = Nk @ W[:3, :3]
        Nk = Nk / np.maximum(np.linalg.norm(Nk, axis=1, keepdims=True), 1e-9)
        # (a ordem dos vértices nunca mudou: a frente do triângulo continua a mesma no espaço do nó)
        P32 = Vk.astype(np.float32)
        p["attributes"]["POSITION"] = _acc(g, P32, "VEC3", 34962, True)
        p["attributes"]["NORMAL"] = _acc(g, Nk.astype(np.float32), "VEC3", 34962)
        if tem_uv:
            p["attributes"]["TEXCOORD_0"] = _acc(g, Uk.astype(np.float32), "VEC2", 34962)
        for at in list(p["attributes"]):
            if at not in ("POSITION", "NORMAL", "TEXCOORD_0"):
                del p["attributes"][at]           # tangente etc.: o Godot refaz
        if not tem_uv:
            p["attributes"].pop("TEXCOORD_0", None)
        idx = np.arange(len(Vk), dtype=np.uint32)
        p["indices"] = _acc(g, idx, "SCALAR", 34963)
    g.salvar(arq)
    print("%s: %d -> %d triângulos (%s)" % (arq.split("/")[-1], antes, len(V), "+".join(grupos)))


def _acc(g, arr, tipo, alvo, mm=False):
    vi = g.add_view(np.ascontiguousarray(arr).tobytes(), alvo)
    d = {"bufferView": vi, "componentType": 5125 if tipo == "SCALAR" else 5126, "count": int(len(arr)), "type": tipo}
    if mm:
        d["min"] = arr.min(0).tolist()
        d["max"] = arr.max(0).tolist()
    g.j["accessors"].append(d)
    return len(g.j["accessors"]) - 1


if __name__ == "__main__":
    a = sys.argv[1:]
    r0, x0 = 0.84, 0.12
    if "--r" in a:
        r0 = float(a[a.index("--r") + 1])
    if "--x" in a:
        x0 = float(a[a.index("--x") + 1])
    for arq in a:
        if arq.endswith(".glb"):
            processar(arq, r0, x0)
