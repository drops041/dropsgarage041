from carro import *; import marcas
from relevo import alisar, tampar
class Ed:
    """edição do carro: apaga triângulos, troca UV, tampa furo, alisa relevo e grava o .glb"""
    def __init__(s, cid):
        s.c = Carro(cid); s.N0 = len(s.c.P); s.toc = set(); s.pos = set(); s.uv = set(); s.ex = {}   # prim -> [(novo, origem)]
        o = 0; s.off = []
        for p in s.c.pr: s.off.append(o); o += len(p['pw'])
    def apagar(s, q):
        s.c.vivo[q] = False; s.toc |= set(np.unique(s.c.PI[q]).tolist())
    def soltos(s, vista, rs, nome='', passes=3, **kw):
        tot = 0
        for k in range(passes):
            n = 0; s.c.render(vista, **kw) if isinstance(vista, str) else s.c.render(**vista)
            for r in rs:
                q, _ = s.c.no_rect(r, 3)
                if len(q): s.apagar(q); n += len(q)
                elif k == 0: print('   !!', s.c.id, vista if isinstance(vista, str) else 'cam', r, 'nada solto')
            tot += n
            if n == 0: break
        return tot
    def novos(s, i, src, P=None, U=None):
        c = s.c; n0 = len(c.P); src = np.asarray(src)
        c.P = np.vstack([c.P, c.P[src] if P is None else P]); c.U = np.ascontiguousarray(np.vstack([c.U, c.U[src] if U is None else U]), np.float32)
        s.ex.setdefault(i, []).extend(zip(range(n0, n0 + len(src)), src.tolist())); s.toc.add(i); return np.arange(n0, n0 + len(src))
    def novos_tri(s, i, T):
        c = s.c; T = np.asarray(T); n = len(T); c.F = np.ascontiguousarray(np.vstack([c.F, T]), np.int32)
        c.M = np.ascontiguousarray(np.r_[c.M, np.full(n, c.pr[i]['mat'])], np.int32); c.PI = np.r_[c.PI, np.full(n, i)]; c.TI = np.r_[c.TI, np.full(n, -1)]; c.vivo = np.r_[c.vivo, np.ones(n, bool)]; c._ilha = None
    def cor_lisa(s, vista, r, cor, mat='.', folga=6, vis=.0):
        """triângulos com textura que aparecem no retângulo e cabem nele: passam a usar um ponto liso da textura"""
        c = s.c; c.render(vista) if isinstance(vista, str) else c.render(**vista); x0, y0, x1, y1 = r
        t = np.unique(c.ID[y0:y1, x0:x1]); t = t[t >= 0]; n = 0
        for i in np.unique(c.PI[t]):
            m = c.pr[i]['mat']
            if m is None or c.tex[m] is None or not re.search(mat, c.mats[m].get('name', '') + '|' + c.pr[i]['nome'].split('/')[-1]): continue
            q = t[c.PI[t] == i]; p, z = c.proj(c.P[c.F[q].ravel()]); p = p.reshape(-1, 3, 2)
            q = q[((p[:, :, 0] > x0 - folga) & (p[:, :, 0] < x1 + folga) & (p[:, :, 1] > y0 - folga) & (p[:, :, 1] < y1 + folga)).all(1)]
            if len(q) == 0: continue
            T = c.tex[m]; d = np.abs(T[:, :, :3].astype(int) - cor).sum(2).astype(np.float32); d = __import__('cv2').blur(d, (5, 5)); y, x = np.unravel_index(d.argmin(), d.shape)
            alvo = ((x + .5) / T.shape[1], (y + .5) / T.shape[0]); v = np.unique(c.F[q]); nv = s.novos(i, v, U=np.tile(np.float32(alvo), (len(v), 1))); mp = dict(zip(v.tolist(), nv.tolist()))
            c.F[q] = np.vectorize(mp.get)(c.F[q]); n += len(q); print('   ', c.id, 'cor lisa', c.mats[m].get('name'), len(q), 'tri ->', T[y, x, :3])
        return n
    def pinta(s, vista, r):
        """cobre uma escrita pequena dentro da textura com a cor de volta (só pra escrita que divide a peça com o resto)"""
        c = s.c; c.render(**vista); x0, y0, x1, y1 = r; t = c.ID[y0:y1, x0:x1]; m = c.M[np.bincount(t[t >= 0]).argmax()]
        uv = c.uvpix[y0:y1, x0:x1][c.M[t] == m] % 1; T = c.tex[m]; H, W = T.shape[:2]
        a, b = (uv.min(0) * [W, H]).astype(int), (uv.max(0) * [W, H]).astype(int) + 1; R = T[a[1]:b[1], a[0]:b[0], :3]
        borda = np.concatenate([R[0], R[-1], R[:, 0], R[:, -1]]); T = T.copy(); T[a[1]:b[1], a[0]:b[0], :3] = np.median(borda, 0)
        k = [i for i, q in s.c.img.items() if q is c.tex[m]][0]; im = c.g.j['images'][k]; f = io.BytesIO(); jp = 'jpeg' in im.get('mimeType', '')
        Image.fromarray(T).convert('RGB' if jp else 'RGBA').save(f, 'JPEG' if jp else 'PNG', **({'quality': 95} if jp else {})); d = f.getvalue(); d += b'\0' * (-len(d) % 4)
        v = c.g.j['bufferViews'][im['bufferView']]; im['bufferView'] = c.g.add_view(d); print('   ', c.id, 'pintou textura', k, T.shape, a, b, im.get('mimeType'))
    def relevo(s, v, r, mat, **kw):
        vs = alisar(s.c, v, r, mat, **kw); pr = set()
        for i, o in enumerate(s.off):
            if ((vs >= o) & (vs < o + len(s.c.pr[i]['pw']))).any(): pr.add(i)
        for i, l in s.ex.items():
            if set(vs.tolist()) & {a for a, _ in l}: pr.add(i)
        s.pos |= pr; s.toc |= pr
    def furo(s, v, r, mat):
        for i, e in list(tampar(s.c, v, r, mat)):
            P = s.c.P[e]; cen = P.reshape(-1, 3).mean(0); u = np.unique(e); nv = s.novos(i, np.r_[u, u[0]], P=np.vstack([s.c.P[u], cen])); mp = dict(zip(u.tolist(), nv.tolist())); ce = nv[-1]
            s.novos_tri(i, [[mp[b], mp[a], ce] for a, b in e]); s.pos.add(i)
    def salvar(s, arq=None):
        c = s.c; g = c.g; nn = getattr(c, 'novaN', {})
        for i in sorted(s.toc):
            p = c.pr[i]; o = s.off[i]; n = len(p['pw']); at = p['prim']['attributes']; ex = s.ex.get(i, [])
            f = c.F[(c.PI == i) & c.vivo]
            mp = {a: n + k for k, (a, _) in enumerate(ex)}
            fl = np.where(f < s.N0, f - o, 0)
            if ex:
                m = f >= s.N0; fl[m] = [mp[x] for x in f[m].tolist()]
            if len(fl) == 0: fl = np.zeros((1, 3), int)
            W3 = p['W'][:3, :3]; W4 = p['W']
            if ex or i in s.pos:
                src = [b for _, b in ex]; raiz = lambda b: b
                loc = []
                for a, b in ex:
                    while b >= s.N0: b = dict(ex)[b]
                    loc.append(b - o)
                for nome in list(at):
                    A = g.accessor(at[nome]); a0 = g.j['accessors'][at[nome]]; B = np.vstack([A, A[loc]]) if loc else A.copy()
                    if nome == 'POSITION':
                        Pw = np.vstack([c.P[o:o + n], c.P[[a for a, _ in ex]]]) if ex else c.P[o:o + n]
                        B = (Pw - W4[:3, 3]) @ np.linalg.inv(W3).T
                    elif nome == 'NORMAL':
                        B = B.astype(float)
                        for gi, w in nn.items():
                            k = gi - o if o <= gi < o + n else mp.get(gi)
                            if k is not None: v = W3.T @ w; B[k] = v / np.linalg.norm(v)
                    elif nome == 'TEXCOORD_0':
                        B = B.astype(float)
                        for k, (a, _) in enumerate(ex): B[n + k] = c.U[a]
                    B = np.ascontiguousarray(B, np.float32) if (a0['componentType'] == 5126 or a0.get('normalized') or nome in ('POSITION', 'NORMAL', 'TEXCOORD_0')) else np.ascontiguousarray(B)
                    vi = g.add_view(B.tobytes(), 34962); d = {"bufferView": vi, "componentType": {np.dtype('float32'): 5126, np.dtype('uint16'): 5123, np.dtype('uint8'): 5121}[B.dtype], "count": len(B), "type": a0['type']}
                    if nome == 'POSITION': d['min'] = B.min(0).tolist(); d['max'] = B.max(0).tolist()
                    g.j['accessors'].append(d); at[nome] = len(g.j['accessors']) - 1
                p['prim'].pop('targets', None)
            idx = np.ascontiguousarray(fl.ravel().astype(np.uint32)); vi = g.add_view(idx.tobytes(), 34963)
            g.j['accessors'].append({"bufferView": vi, "componentType": 5125, "count": int(len(idx)), "type": "SCALAR"}); p['prim']['indices'] = len(g.j['accessors']) - 1
        g.salvar(arq or c.arq)
