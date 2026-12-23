"""(23/12) gera ferramentas/mocap_clipes.json: laços de andar/trotar/correr/parado tirados da captura de movimento
da CMU (uso livre), prontos pra ferramentas/mocap_avatar.gd passar pro esqueleto do avatar.
Arquivos .bvh: github.com/una-dinosauria/cmu-mocap (conversão do B. Hahne, sem restrição de uso).
Uso: python3 mocap_clipes.py pasta_dos_bvh mocap_clipes.json"""
import numpy as np, sys, json, os
sys.path.insert(0, os.path.dirname(__file__))
from bvh_passo import ler, fk

MAPA = {"Hips": "Hips", "Spine": "LowerBack", "Spine1": "Spine", "Spine2": "Spine1", "Neck": "Neck1", "Head": "Head"}
for L in ("Left", "Right"):
    for o in ("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase"):
        MAPA[L + o] = L + o
FPS = 60

def quat(m):
    """matrizes (F,3,3) -> quaternions xyzw contínuos"""
    F = m.shape[0]; q = np.zeros((F, 4))
    K = np.zeros((F, 4, 4))
    K[:,0,0]=m[:,0,0]-m[:,1,1]-m[:,2,2]; K[:,1,1]=m[:,1,1]-m[:,0,0]-m[:,2,2]; K[:,2,2]=m[:,2,2]-m[:,0,0]-m[:,1,1]; K[:,3,3]=m[:,0,0]+m[:,1,1]+m[:,2,2]
    K[:,0,1]=K[:,1,0]=m[:,0,1]+m[:,1,0]; K[:,0,2]=K[:,2,0]=m[:,0,2]+m[:,2,0]; K[:,1,2]=K[:,2,1]=m[:,1,2]+m[:,2,1]
    K[:,0,3]=K[:,3,0]=m[:,2,1]-m[:,1,2]; K[:,1,3]=K[:,3,1]=m[:,0,2]-m[:,2,0]; K[:,2,3]=K[:,3,2]=m[:,1,0]-m[:,0,1]
    w, v = np.linalg.eigh(K/3); q = v[:, :, -1]
    for i in range(1, F):
        if np.dot(q[i], q[i-1]) < 0: q[i] = -q[i]
    return q

def suave(x, n):
    n = max(1, int(n)) | 1; k = np.hanning(n+2)[1:-1]; k /= k.sum(); p = n//2
    return np.stack([np.convolve(np.pad(c, p, 'edge'), k, 'valid') for c in x.T], 1) if x.ndim > 1 else np.convolve(np.pad(x, p, 'edge'), k, 'valid')

def carregar(arq, ref=None):
    nos, d, dt = ler(arq); R, P = fk(nos, d); n = {x['nome']: i for i, x in enumerate(nos)}
    perna = np.linalg.norm(nos[n['LeftLeg']]['off']) + np.linalg.norm(nos[n['LeftFoot']]['off'])
    P = P / perna                                       # tudo em "pernas" (coxa + canela = 1)
    D = {a: R[1:, n[b]] @ R[0, n[b]].T for a, b in MAPA.items()}    # giro no mundo em relação à pose T
    pos = {a: P[1:, n[b]] for a, b in MAPA.items()}
    t = np.arange(len(d)-1)*dt; tn = np.arange(0, t[-1], 1/FPS)
    pos = {a: np.stack([np.interp(tn, t, v[:, k]) for k in range(3)], 1) for a, v in pos.items()}
    Q = {}
    for a, m in D.items():
        q = quat(m); q = np.stack([np.interp(tn, t, q[:, k]) for k in range(4)], 1); q = suave(q, 5); Q[a] = q/np.linalg.norm(q, axis=1, keepdims=True)
    return pe_chato(Q, pos), pos, np.array(P[0, n['Hips']])

def girav(q, v):
    """gira o vetor v pelos quaternions q"""
    u = q[:, :3]; w = q[:, 3:4]; t = 2*np.cross(u, v); return v + w*t + np.cross(u, t)

def pe_chato(Q, pos):
    """a pose T da captura não tem o pé exatamente chato: acha os quadros em que o pé está plantado e faz a sola ficar
    paralela ao chão neles (senão o tênis anda com o bico levantado)"""
    for L in ('Left', 'Right'):
        vp = np.linalg.norm(np.gradient(pos[L+'Foot'], 1/FPS, axis=0), axis=1) + np.linalg.norm(np.gradient(pos[L+'ToeBase'], 1/FPS, axis=0), axis=1)
        alt = pos[L+'Foot'][:, 1]; ok = alt < np.percentile(alt, 45)
        lim = np.percentile(vp[ok], 25); s = ok & (vp <= lim)
        for o in ('Foot', 'ToeBase'):
            inv = Q[L+o][s]*[-1, -1, -1, 1]; u = np.median(girav(inv, np.broadcast_to([0, 1.0, 0], (s.sum(), 3))), 0); u /= np.linalg.norm(u)
            c = np.cross([0, 1.0, 0], u); w = 1+u[1]; q = np.array([*c, w]); q /= np.linalg.norm(q)
            print('   ', L+o, 'correção', round(np.degrees(2*np.arccos(min(1, q[3]))), 1), 'graus em', s.sum(), 'quadros')
            Q[L+o] = qmul(Q[L+o], np.broadcast_to(q, Q[L+o].shape))
    return Q

def qmul(a, b):
    ax, ay, az, aw = np.moveaxis(a, -1, 0); bx, by, bz, bw = np.moveaxis(b, -1, 0)
    return np.stack([aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw, aw*bw-ax*bx-ay*by-az*bz], -1)

def yaw_q(a): a = np.atleast_1d(a); return np.stack([0*a, np.sin(a/2), 0*a, np.cos(a/2)], -1)
def yaw_v(a, v):
    c, s = np.cos(a), np.sin(a); return np.stack([c*v[...,0]+s*v[...,2], v[...,1], -s*v[...,0]+c*v[...,2]], -1)

def girar(Q, pos, a):
    q = yaw_q(a)
    return {k: qmul(np.broadcast_to(q, v.shape), v) for k, v in Q.items()}, {k: yaw_v(a, v) for k, v in pos.items()}

def dist(Q, i, j):
    s = 0
    for k in Q:
        p = 2.0 if 'Leg' in k or 'Arm' in k or k in ('Hips', 'Spine2') else 0.6
        s += p*(1-abs(np.dot(Q[k][i], Q[k][j])))
    return s

def laco(Q, pos, i, j, reto=True):
    """corta [i, j), tira o deslocamento, endireita o rumo e fecha o laço espalhando a diferença pelo ciclo"""
    h = pos['Hips']; desl = h[j]-h[i]; T = (j-i)/FPS; vel = np.hypot(desl[0], desl[2])/T
    a = -np.arctan2(desl[0], desl[2]) if reto else 0.0
    Q, pos = girar(Q, pos, a); h = pos['Hips']; n = j-i; f = np.arange(n+1)/n
    out = {}
    for k, q in Q.items():
        q = q[i:j+1].copy(); ini, fim = q[0], q[-1]
        if np.dot(ini, fim) < 0: ini = -ini
        e = qmul(ini[None], (fim*[-1,-1,-1,1])[None])[0]
        if e[3] < 0: e = -e
        ang = 2*np.arctan2(np.linalg.norm(e[:3]), e[3]); eixo = e[:3]/max(1e-9, np.linalg.norm(e[:3]))
        w = f-0.5                                       # metade do erro em cada ponta: ninguém dá tranco
        c = np.concatenate([eixo[None]*np.sin(w*ang/2)[:, None], np.cos(w*ang/2)[:, None]], 1)
        q = qmul(c, q); out[k] = q/np.linalg.norm(q, axis=1, keepdims=True)
    p = h[i:j+1].copy(); d = p[-1]-p[0]
    p -= f[:, None]*d; p -= np.array([p[:-1, 0].mean(), 0, p[:-1, 2].mean()])
    return out, p, vel

def ciclos(Q, pos, vmin, dur, voltas=1):
    """melhor volta: mesmo pé, rumo reto, menor diferença entre começo e fim"""
    h = suave(pos['Hips'], 25); v = np.gradient(h, 1/FPS, axis=0); vel = np.hypot(v[:,0], v[:,2]); n = len(h); melhor = None
    lo, hi = int(dur[0]*FPS*voltas), int(dur[1]*FPS*voltas)
    for i in range(0, n-lo, 2):
        for j in range(i+lo, min(n-1, i+hi), 1):
            if vel[i:j].min() < vmin: continue
            r = np.arctan2(v[i:j, 0], v[i:j, 2]); r = np.unwrap(r)
            if np.ptp(r) > 0.5: continue
            c = dist(Q, i, j) + 0.02*np.ptp(r) + 0.05*abs(pos['Hips'][i,1]-pos['Hips'][j,1])
            if melhor is None or c < melhor[0]: melhor = (c, i, j)
    return melhor

def parado(Q, pos, t0, t1, minimo=4.0):
    """trecho em pé no lugar: acha começo e fim parecidos, vira pra frente e fecha o laço"""
    i0, i1 = int(t0*FPS), min(int(t1*FPS), len(pos['Hips'])-1); melhor = None
    for i in range(i0, i1-int(minimo*FPS), 4):
        for j in range(i+int(minimo*FPS), i1, 4):
            pe = sum(np.linalg.norm(pos[k][i]-pos[k][j]) for k in ('LeftFoot', 'RightFoot', 'Hips'))
            c = dist(Q, i, j) + 1.5*pe - 0.004*(j-i)/FPS
            if melhor is None or c < melhor[0]: melhor = (c, i, j)
    c, i, j = melhor
    x = np.array([1.0, 0, 0]); q = Q['Hips'][i:j]                       # pra onde a bacia olha, na média
    fz = np.stack([2*(q[:,0]*q[:,2]+q[:,1]*q[:,3]), 1-2*(q[:,0]**2+q[:,1]**2)], 1).mean(0)
    Q, pos = girar(Q, pos, -np.arctan2(fz[0], fz[1]))
    q, p, _ = laco(Q, pos, i, j, reto=False)
    pes = (pos['LeftFoot'][i:j]+pos['RightFoot'][i:j])/2; p[:, [0, 2]] += (pos['Hips'][i:j].mean(0)-pes.mean(0))[[0, 2]]
    return {k: v[:-1] for k, v in q.items()}, p[:-1], c, i, j


def reamostrar(q, m):
    n = len(q); x = np.arange(m)*n/m; i = np.floor(x).astype(int); f = (x-i)[:, None]; a = q[i % n]; b = q[(i+1) % n].copy()
    if q.shape[1] == 4:
        s = np.sum(a*b, 1) < 0; b[s] = -b[s]; r = a*(1-f)+b*f; return r/np.linalg.norm(r, axis=1, keepdims=True)
    return a*(1-f)+b*f


def misturar(a, b, k):
    """gingado: mistura dois passos já na mesma fase (os dois começam com o pé esquerdo na frente)"""
    n = round(((1-k)*a['dur']+k*b['dur'])*FPS); r = dict(a); r['q'] = {}
    for o in a['q']:
        x = reamostrar(np.array(a['q'][o]).reshape(-1, 4), n); y = reamostrar(np.array(b['q'][o]).reshape(-1, 4), n)
        s = np.sum(x*y, 1) < 0; y[s] = -y[s]; z = x*(1-k)+y*k; r['q'][o] = np.round(z/np.linalg.norm(z, axis=1, keepdims=True), 5).ravel().tolist()
    x = reamostrar(np.array(a['p']).reshape(-1, 3), n); y = reamostrar(np.array(b['p']).reshape(-1, 3), n)
    r['p'] = np.round(x*(1-k)+y*k, 5).ravel().tolist(); r['dur'] = n/FPS; r['vel'] = (1-k)*a['vel']+k*b['vel']; r['arq'] = a['arq']+'+'+b['arq']
    return r

if __name__ == '__main__':
    pasta, saida = sys.argv[1:3]
    fora = len(sys.argv) <= 3
    LISTA = json.loads(sys.argv[3]) if not fora else [
        ("_casual", "104_19", 1.1, [0.9, 1.4], 1), ("_malandro", "91_12", 0.9, [0.9, 1.6], 1),
        ("anda", ["_casual", "_malandro"], "mistura", 0.45, 0),       # andar com gingado: passo casual + jeito malandro
        ("trote", "104_04", 2.5, [0.6, 0.95], 1), ("corre", "16_46", 3.3, [0.55, 0.9], 1),
        ("parado", "82_08", "parado", [0, 9.0], 1),                   # em pé, trocando o peso e olhando em volta
        ("parado_b", "40_10", "parado", [18.5, 24.8], 1),             # coça a cabeça, mão na cintura
        ("parado_c", "40_11", "parado", [0, 5.7], 1)]                 # olha pra baixo, mexe o braço
    res = {}
    for nome, arq, vmin, dur, voltas in LISTA:
        if vmin == 'mistura':
            res[nome] = misturar(res[arq[0]], res[arq[1]], dur); print(nome, arq, dur, 'dur', res[nome]['dur']); continue
        Q, pos, h0 = carregar(f'{pasta}/{arq}.bvh')
        if vmin == 'parado':
            q, p, c, i, j = parado(Q, pos, *dur)
            res[nome] = dict(arq=arq, dur=len(p)/FPS, vel=0.0, voltas=1, alt=float(h0[1]), fps=FPS, parado=1,
                             q={k: np.round(v, 5).ravel().tolist() for k, v in q.items()}, p=np.round(p, 5).ravel().tolist())
            print(nome, arq, f'erro {c:.4f} t {i/FPS:.2f}-{j/FPS:.2f}'); continue
        m = ciclos(Q, pos, vmin, dur, voltas)
        if m is None: print(nome, arq, 'nada'); continue
        c, i, j = m
        a = -np.arctan2(*(pos['Hips'][j]-pos['Hips'][i])[[0, 2]])
        _, pr = girar(Q, pos, a)
        fr = (pr['LeftFoot']-pr['Hips'])[i:j, 2]; per = (j-i)//voltas
        q, p, vel = laco(Q, pos, i, j)
        s = int(np.argmax(fr[:per])); idx = (np.arange(j-i)+s) % (j-i)
        q = {k: v[idx] for k, v in q.items()}; p = p[idx]
        res[nome] = dict(arq=arq, dur=(j-i)/FPS, vel=float(vel), voltas=voltas, alt=float(h0[1]), fps=FPS, voa=vmin >= 2.0,
                         q={k: np.round(v, 5).ravel().tolist() for k, v in q.items()}, p=np.round(p, 5).ravel().tolist())
        print(nome, arq, f'erro {c:.4f} t {i/FPS:.2f}-{j/FPS:.2f} passada {(j-i)/FPS/voltas:.2f}s vel {vel:.2f} pernas/s = {vel*0.88:.2f} m/s; quadril alt {p[:,1].mean():.3f} (T {h0[1]:.3f})')
    for k, r in res.items():              # olhar na linha do horizonte (na média): a faixa de cabeça da captura fica inclinada
        q = np.array(r['q']['Head']).reshape(-1, 4); f = girav(q, np.broadcast_to([0, 0, 1.0], (len(q), 3))).mean(0)
        inc = np.arctan2(f[1], np.hypot(f[0], f[2])); a = np.clip(inc+np.radians(4), -0.5, 0.5)
        r['q']['Head'] = np.round(qmul(np.broadcast_to([np.sin(a/2), 0, 0, np.cos(a/2)], q.shape), q), 5).ravel().tolist()
        print(k, 'cabeça estava', round(np.degrees(inc), 1), 'graus')
    if fora: res = {k: v for k, v in res.items() if not k.startswith('_')}
    json.dump(res, open(saida, 'w'), separators=(',', ':'))
