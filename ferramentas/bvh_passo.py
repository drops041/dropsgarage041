"""(23/12) captura de movimento de verdade (CMU Graphics Lab, mocap.cs.cmu.edu, uso livre) -> passos em laço.
Lê .bvh, acha as passadas pelo pé que toca o chão, corta uma volta inteira, tira o deslocamento e fecha o laço."""
import numpy as np, sys, re

def ler(arq):
    toks = open(arq).read().split()
    i = 0; nos = []; pilha = []; atual = None
    while toks[i] != 'MOTION':
        t = toks[i]
        if t in ('ROOT', 'JOINT'):
            nos.append(dict(nome=toks[i+1], pai=pilha[-1] if pilha else -1, off=None, can=[])); atual = len(nos)-1; i += 2
        elif t == 'End':
            nos.append(dict(nome=nos[pilha[-1]]['nome']+'_fim', pai=pilha[-1], off=None, can=[])); atual = len(nos)-1; i += 2
        elif t == '{': pilha.append(atual); i += 1
        elif t == '}': pilha.pop(); i += 1
        elif t == 'OFFSET': nos[atual]['off'] = np.array([float(x) for x in toks[i+1:i+4]]); i += 4
        elif t == 'CHANNELS':
            n = int(toks[i+1]); nos[atual]['can'] = toks[i+2:i+2+n]; i += 2+n
        else: i += 1
    i += 1; n = int(toks[i+1]); dt = float(toks[i+4]); i += 5
    d = np.array(toks[i:], dtype=float).reshape(n, -1)
    return nos, d, dt

def rot(eixo, g):
    a = np.radians(g); c, s = np.cos(a), np.sin(a); z = np.zeros_like(a); u = np.ones_like(a)
    m = {'X': [[u,z,z],[z,c,-s],[z,s,c]], 'Y': [[c,z,s],[z,u,z],[-s,z,c]], 'Z': [[c,-s,z],[s,c,z],[z,z,u]]}[eixo]
    return np.moveaxis(np.array(m), -1, 0)

def fk(nos, d):
    F = d.shape[0]; R = []; P = []; k = 0
    for no in nos:
        r = np.tile(np.eye(3), (F,1,1)); t = np.tile(no['off'], (F,1))
        for c in no['can']:
            v = d[:, k]; k += 1
            if c.endswith('position'): t[:, 'XYZ'.index(c[0])] = v
            else: r = r @ rot(c[0], v)
        p = no['pai']
        if p < 0: R.append(r); P.append(t)
        else: R.append(R[p] @ r); P.append(P[p] + np.einsum('fij,fj->fi', R[p], t))
    return np.array(R).transpose(1,0,2,3), np.array(P).transpose(1,0,2)

if __name__ == '__main__':
    for a in sys.argv[1:]:
        nos, d, dt = ler(a); R, P = fk(nos, d); n = {x['nome']: i for i, x in enumerate(nos)}
        h = P[1:, n['Head']][:,1].max() - min(P[1:, n['LeftToeBase']][:,1].min(), P[1:, n['RightToeBase']][:,1].min())
        esc = 1.0  # polegadas do CMU
        hips = P[:, n['Hips']]; v = np.linalg.norm(np.diff(hips[:, [0,2]], axis=0), axis=1)/dt
        perna = P[1, n['LeftUpLeg'],1] - P[1, n['LeftFoot'],1]
        k = 0.88/ (abs(np.linalg.norm(nos[n['LeftLeg']]['off'])) + np.linalg.norm(nos[n['LeftFoot']]['off']))
        j = max(1, int(0.25/dt)); vs = np.convolve(v, np.ones(j)/j, 'same')*k
        print(a, 'quadros', len(d), 'dt', round(dt,4), 'dur', round(len(d)*dt,1), 'k', round(k,4), 'vel p10/50/90', np.round(np.percentile(vs[2:], [10,50,90]),2))
