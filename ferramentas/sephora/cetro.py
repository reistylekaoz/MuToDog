"""Prende o cetro da Séphora só na mão direita, girado pra ficar em pé com o braço abaixado (idle).
Entrada: sephora_tripo.glb (Tripo, rig Mixamo) + calc.json (node cetro.mjs sephora_tripo.glb calc).
Saída: sephora_cetro.glb."""
import json, numpy as np, glb
def quat_mat(x,y,z,w):
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
c=json.load(open('calc.json')); R=quat_mat(*c['quat']); g=np.array(c['grip']); desl=c['desliza']*np.array(c['eixo'])
import sys; ENT=sys.argv[1] if len(sys.argv)>1 else 'sephora_tripo.glb'
j,b=glb.ler(ENT); at=j['meshes'][0]['primitives'][0]['attributes']
idx=np.load('cetro_idx.npy')
P=glb.acc(j,b,at['POSITION']); N=glb.acc(j,b,at['NORMAL']); J=glb.acc(j,b,at['JOINTS_0']); W=glb.acc(j,b,at['WEIGHTS_0'])
# eixo passa pelo centro da mão (palma.npy), não pelo ponto onde o cetro cruzava a mão
pal=np.load('palma.npy'); e=np.array(c['eixo']); off=(pal-g)-np.dot(pal-g,e)*e
P[idx]=(P[idx]-g)@R.T+g+desl+off; N[idx]=N[idx]@R.T
J[idx]=[c['hi'],0,0,0]; W[idx]=[1,0,0,0]
# capa (e cabelo) abaixo dos ombros vinha presa nos braços e na cabeça: levanta quando o braço desce.
# Passa pra coluna, do peito (Spine2) ao quadril (Hips), misturando pela altura da pose em T.
nomes=[j['nodes'][i]['name'].replace('mixamorig:','') for i in j['skins'][0]['joints']]
ix={n:i for i,n in enumerate(nomes)}
solto=[ix[n] for n in ('LeftArm','RightArm','LeftShoulder','RightShoulder','Head','Neck')]
P0=glb.acc(j,b,at['POSITION']); fora=np.ones(len(P0),bool); fora[idx]=False
peso_solto=np.where(np.isin(J,solto),W,0).sum(1)
capa=fora&(P0[:,1]<0.68)&(peso_solto>0.5)
degraus=[(0.62,'Spine2'),(0.50,'Spine1'),(0.38,'Spine'),(0.20,'Hips')]
for v in np.where(capa)[0]:
    y=P0[v,1]; hs=[h for h,_ in degraus]
    if y>=hs[0]: J[v]=[ix['Spine2'],0,0,0]; W[v]=[1,0,0,0]; continue
    if y<=hs[-1]: J[v]=[ix['Hips'],0,0,0]; W[v]=[1,0,0,0]; continue
    for (h1,n1),(h2,n2) in zip(degraus,degraus[1:]):
        if h2<=y<h1: t=(y-h2)/(h1-h2); J[v]=[ix[n1],ix[n2],0,0]; W[v]=[t,1-t,0,0]
print('capa passada pra coluna:',capa.sum(),'vértices')
for k,a in (('POSITION',P),('NORMAL',N),('JOINTS_0',J),('WEIGHTS_0',W)): glb.gravar_acc(j,b,at[k],a)
glb.escrever('sephora_cetro.glb',j,b); print('cetro preso na mão:',len(idx),'vértices')
