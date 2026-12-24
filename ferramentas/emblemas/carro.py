import os, sys, io, ctypes, json, re
import numpy as np
from PIL import Image, ImageDraw
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI + '/..')
from glb_io import GLB
RAIZ = os.path.abspath(AQUI + '/../..') + '/'; SAIDA = '/tmp/emblemas/'; os.makedirs(SAIDA, exist_ok=True)
SO = SAIDA + 'rast.so'; os.path.exists(SO) or __import__('subprocess').run(['gcc', '-O3', '-march=native', '-shared', '-fPIC', '-o', SO, AQUI + '/rast.c', '-lm'], check=True)
L = ctypes.CDLL(SO)
CARROS = {c['id']: c for c in json.load(open(RAIZ + 'carros.json', encoding='utf-8'))}

class Carro:
    def __init__(s, cid, arq=None):
        s.id = cid; s.d = CARROS.get(cid, {'W': 0.5, 'axF': 1, 'axR': -1}); s.arq = arq or RAIZ + 'modelos/carros/%s.glb' % cid
        s.g = GLB(s.arq); g = s.g; s.pr = g.primitivas()
        P = []; U = []; F = []; M = []; PI = []; TI = []; o = 0
        s.mats = g.j.get('materials', []); nm = len(s.mats)
        for i, p in enumerate(s.pr):
            uv = g.accessor(p['prim']['attributes']['TEXCOORD_0']).astype(np.float32) if 'TEXCOORD_0' in p['prim']['attributes'] else np.zeros((len(p['pw']), 2), np.float32)
            f = p['idx'][:len(p['idx']) // 3 * 3].reshape(-1, 3)
            P.append(p['pw']); U.append(uv); F.append(f + o); M.append(np.full(len(f), p['mat'] if p['mat'] is not None else nm)); PI.append(np.full(len(f), i)); TI.append(np.arange(len(f))); o += len(p['pw'])
        s.P = np.vstack(P); s.U = np.ascontiguousarray(np.vstack(U), np.float32); s.F = np.ascontiguousarray(np.vstack(F), np.int32)
        s.M = np.ascontiguousarray(np.concatenate(M), np.int32); s.PI = np.concatenate(PI); s.TI = np.concatenate(TI)
        s.img = {}; s.cor = np.ones((nm + 1, 4), np.float32); s.tex = [None] * (nm + 1)
        for i, m in enumerate(s.mats):
            pb = m.get('pbrMetallicRoughness', {}); s.cor[i] = pb.get('baseColorFactor', [1, 1, 1, 1])
            t = pb.get('baseColorTexture')
            if t is None: t = m.get('extensions', {}).get('KHR_materials_pbrSpecularGlossiness', {}).get('diffuseTexture')
            if t is not None: s.tex[i] = s.imagem(g.j['textures'][t['index']].get('source'))
            if m.get('alphaMode', 'OPAQUE') == 'OPAQUE': s.cor[i, 3] = 1
            n = m.get('name', '').lower()
            if 'glass' in n or 'vidro' in n or 'window' in n: s.cor[i, 3] = 0
        s.vivo = np.ones(len(s.F), bool); s._ilha = None
        s.lo, s.hi = s.P.min(0), s.P.max(0)
    def imagem(s, k):
        if k is None: return None
        if k not in s.img:
            im = s.g.j['images'][k]
            b = s.g.view_bytes(im['bufferView'])
            s.img[k] = np.array(Image.open(io.BytesIO(b)).convert('RGBA'))
        return s.img[k]
    def vista(s, v):
        d = s.d; w = d['W'] / 2; zf, zt = s.hi[2], s.lo[2]; zm = (zf + zt) / 2; q = (zf - zt) / 4
        return {'F': ([0, .95, zf + 1.6], [0, .72, zf], 44), 'T': ([0, 1.15, zt - 1.7], [0, .8, zt], 44),
                'E1': ([w + 1.7, .75, zm + q], [0, .7, zm + q], 44), 'E2': ([w + 1.7, .75, zm - q], [0, .7, zm - q], 44),
                'D1': ([-w - 1.7, .75, zm + q], [0, .7, zm + q], 44), 'D2': ([-w - 1.7, .75, zm - q], [0, .7, zm - q], 44)}[v]
    def render(s, cam, W=1200, H=640, alvo=None, fov=None):
        if isinstance(cam, str): cam, alvo, fov = s.vista(cam)
        cam = np.array(cam, float); alvo = np.array(alvo, float)
        z = alvo - cam; z /= np.linalg.norm(z); x = np.cross(z, [0, 1, 0]); x /= np.linalg.norm(x); y = np.cross(x, z)
        s.R = np.stack([x, y, z]); s.cam = cam; s.f = H / 2 / np.tan(np.radians(fov) / 2); s.W, s.H = W, H
        C = np.ascontiguousarray((s.P - cam) @ s.R.T, np.float32)
        vi = np.where(s.vivo)[0]; F = np.ascontiguousarray(s.F[vi]); M = np.ascontiguousarray(s.M[vi])
        n = len(s.tex); A = (ctypes.c_void_p * n)(); AW = np.zeros(n, np.int32); AH = np.zeros(n, np.int32); s._k = []
        for i, t in enumerate(s.tex):
            if t is not None and s.mats[i].get('alphaMode', 'OPAQUE') != 'OPAQUE':
                a = np.ascontiguousarray(t[:, :, 3]); s._k.append(a); A[i] = a.ctypes.data; AH[i], AW[i] = a.shape
        AC = np.ascontiguousarray(s.cor[:, 3].copy(), np.float32)
        Z = np.zeros(W * H, np.float32); ID = np.zeros(W * H, np.int32); B = np.zeros(W * H * 3, np.float32)
        p = lambda a: a.ctypes.data_as(ctypes.c_void_p)
        L.rast(W, H, p(C), p(s.U), p(F), p(M), len(F), A, p(AW), p(AH), p(AC), ctypes.c_float(s.f), ctypes.c_float(.03), p(Z), p(ID), p(B))
        id_ = ID.copy(); ok = ID >= 0; id_[ok] = vi[ID[ok]]; s.ID = id_.reshape(H, W); s.B = B.reshape(H, W, 3)
        rgb = np.full((W * H, 3), 150, np.float32); t = id_[ok]
        fv = s.F[t]; uv = (s.U[fv] * B.reshape(-1, 3)[ok][:, :, None]).sum(1); mt = s.M[t]
        c = s.cor[mt][:, :3] ** (1 / 2.2) * 255
        for i in np.unique(mt):
            if s.tex[i] is not None:
                k = mt == i; T = s.tex[i]; u = uv[k] % 1
                c[k] *= T[np.minimum((u[:, 1] * T.shape[0]).astype(int), T.shape[0] - 1), np.minimum((u[:, 0] * T.shape[1]).astype(int), T.shape[1] - 1), :3] / 255.
        nn = np.cross(s.P[fv[:, 1]] - s.P[fv[:, 0]], s.P[fv[:, 2]] - s.P[fv[:, 0]]); nn /= np.linalg.norm(nn, axis=1)[:, None] + 1e-12
        l = np.abs(nn @ s.R.T @ np.array([.35, .45, -.82])); lx = np.abs(nn @ np.array([.3, .8, .5]) / 1)
        rgb[ok] = np.clip((c * .8 + 38) * (.35 + .5 * l + .3 * lx)[:, None], 0, 255)
        s.rgb = rgb.reshape(H, W, 3).astype(np.uint8); s.uvpix = np.zeros((W * H, 2), np.float32); s.uvpix[ok] = uv; s.uvpix = s.uvpix.reshape(H, W, 2)
        return Image.fromarray(s.rgb)
    def proj(s, P):
        C = (P - s.cam) @ s.R.T; return np.stack([s.W / 2 + s.f * C[:, 0] / C[:, 2], s.H / 2 - s.f * C[:, 1] / C[:, 2]], 1), C[:, 2]
    @property
    def ilha(s):
        if s._ilha is None:
            from scipy.sparse import coo_matrix
            from scipy.sparse.csgraph import connected_components
            pv = np.zeros(len(s.P), np.int64)
            for k in range(3): pv[s.F[:, k]] = s.PI
            ch = np.column_stack([np.round(s.P / 2e-4).astype(np.int64), pv]); _, inv = np.unique(ch, axis=0, return_inverse=True); inv = inv.ravel()
            f = inv[s.F]; n = inv.max() + 1
            g = coo_matrix((np.ones(len(f) * 2, np.int8), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n))
            _, lab = connected_components(g, False); s._ilha = lab[f[:, 0]]
        return s._ilha
    def no_rect(s, r, margem=6, tudo=False):
        """ilhas que aparecem no retângulo e cabem inteiras nele -> (triângulos soltos, triângulos visíveis de ilhas grandes)"""
        x0, y0, x1, y1 = r; t = np.unique(s.ID[y0:y1, x0:x1]); t = t[t >= 0]
        il = np.unique(s.ilha[t]); soltos = []; grandes = []
        for i in il:
            q = np.where((s.ilha == i) & s.vivo)[0]; p, z = s.proj(s.P[np.unique(s.F[q])])
            if (p[:, 0] >= x0 - margem).all() and (p[:, 0] <= x1 + margem).all() and (p[:, 1] >= y0 - margem).all() and (p[:, 1] <= y1 + margem).all(): soltos.append(q)
            else: grandes.append(np.intersect1d(t, q))
        return (np.concatenate(soltos) if soltos else np.array([], int)), grandes
    def desc(s, q):
        out = []
        for i in np.unique(s.PI[q]):
            k = q[s.PI[q] == i]; m = s.pr[i]['mat']; P = s.P[np.unique(s.F[k])]
            out.append('%s | %s | tex=%s | %d tri de %d | z %.3f..%.3f' % (s.pr[i]['nome'].split('/')[-1], s.mats[m].get('name') if m is not None else '-', None if m is None or s.tex[m] is None else s.tex[m].shape[:2], len(k), (s.PI == i).sum(), P[:, 2].min(), P[:, 2].max()))
        return out
TETO = {l.split()[0]: float(l.split()[1]) for l in open(AQUI + '/teto.txt')}
MAO_DIR = {'hilux', 'fortuner', 'monaro'}
def vista_volante(c, dx=0., fov=44):
    s = -1 if c.id in MAO_DIR else 1; t = TETO[c.id]; aF = c.d['axF']; pic = c.d.get('picape')
    z = aF - (1.45 if pic else 1.55); x = s * .37 + dx
    return dict(cam=[x, t - .30, z], alvo=[x, t - .56, z + .75], fov=fov)
