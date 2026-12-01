"""Junta as animações boas dos GLB da Tripo (mesma malha e mesmo esqueleto) num só: sephora_boss.glb.
Base: sephora.glb (cetro na mão, capa na coluna, mão pintada). Nomes curtos pro cliente."""
import numpy as np, glb
ESCOLHA=[('sephora.glb','idle','parada'),('sephora.glb','cast_a_spell','magia'),('sephora.glb','defeat_03','morte'),
         ('sephora.glb','angry_02','furia'),('sephora_andar.glb','Faça o personagem andando','andar'),
         ('sephora_ataque.glb','Attack with staff','ataque')]
j,b=glb.ler('sephora.glb'); nomes_no=[n.get('name') for n in j['nodes']]
novas=[]
def anexar(arr,comp,tipo):
    global b
    o=len(b)+(-len(b)%4); b+=b'\0'*(o-len(b)); d=np.ascontiguousarray(arr).tobytes(); b+=d
    j['bufferViews'].append({'buffer':0,'byteOffset':o,'byteLength':len(d)})
    a={'bufferView':len(j['bufferViews'])-1,'componentType':comp,'count':len(arr),'type':tipo}
    if tipo=='SCALAR': a['min']=[float(arr.min())]; a['max']=[float(arr.max())]
    j['accessors'].append(a); return len(j['accessors'])-1
for arq,pref,nome in ESCOLHA:
    js,bs=glb.ler(arq); an=[a for a in js['animations'] if a['name'].startswith(pref)][0]
    smp=[]
    for s in an['samplers']:
        ti=glb.acc(js,bs,s['input']).ravel(); vo=glb.acc(js,bs,s['output'])
        tipo=js['accessors'][s['output']]['type']
        smp.append({'input':anexar(ti.astype(np.float32),5126,'SCALAR'),'output':anexar(vo.astype(np.float32),5126,tipo),'interpolation':s.get('interpolation','LINEAR')})
    ch=[{'sampler':c['sampler'],'target':{'node':nomes_no.index(js['nodes'][c['target']['node']].get('name')),'path':c['target']['path']}} for c in an['channels']]
    novas.append({'name':nome,'samplers':smp,'channels':ch}); print(nome,'<-',arq,len(ch),'canais')
j['animations']=novas
# os dados antigos das animações ficam soltos no buffer: tira as views/accessors que ninguém usa mais
b=glb.compactar(j,b); glb.escrever('sephora_boss.glb',j,b)
