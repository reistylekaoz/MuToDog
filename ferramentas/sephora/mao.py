"""Preenche, com a textura vizinha, a parte da mão que ficava escondida pelo cetro na pose em T.
Lê sephora_cetro.glb, grava sephora.glb (resultado final) e mao_mascara.png (o que foi pintado)."""
import io, numpy as np, glb
from PIL import Image, ImageDraw
j,b=glb.ler('sephora_cetro.glb'); pr=j['meshes'][0]['primitives'][0]; at=pr['attributes']
import sys; SAI=sys.argv[1] if len(sys.argv)>1 else 'sephora.glb'
base,_=glb.ler('sephora_tripo.glb'),None
jb,bb=base; P=glb.acc(jb,bb,at['POSITION'])            # posição da pose em T, antes do giro
I=glb.acc(j,b,pr['indices']).reshape(-1,3); UV=glb.acc(j,b,at['TEXCOORD_0'])
cet=np.zeros(len(P),bool); cet[np.load('cetro_idx.npy')]=True
perto=(~cet)&(np.hypot(P[:,0]+0.309,P[:,2]-0.048)<0.02)&(P[:,1]>0.6)&(P[:,1]<0.85)
tris=I[perto[I].any(1)&~cet[I].any(1)]
ii=j['images'][0]['bufferView']; bv=j['bufferViews'][ii]; o=bv.get('byteOffset',0)
tex=np.asarray(Image.open(io.BytesIO(bytes(b[o:o+bv['byteLength']]))).convert('RGB')).astype(np.float32)
H,W=tex.shape[:2]; m=Image.new('L',(W,H)); d=ImageDraw.Draw(m)
for t in tris: d.polygon([(UV[k,0]*W,UV[k,1]*H) for k in t],fill=255)
buraco=np.asarray(m)>0; print('triângulos da mão:',len(tris),'pixels a pintar:',buraco.sum())
Image.fromarray((buraco*255).astype(np.uint8)).save('mao_mascara.png')
conhecido=~buraco; c=tex*conhecido[...,None]; n=conhecido.astype(np.float32)
while not conhecido.all():
    s=np.zeros_like(c); k=np.zeros_like(n)
    for dy,dx in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(1,-1),(-1,1)):
        s+=np.roll(c,(dy,dx),(0,1)); k+=np.roll(n,(dy,dx),(0,1))
    novo=(~conhecido)&(k>0)
    c[novo]=s[novo]/k[novo,None]; n[novo]=1; conhecido|=novo
out=io.BytesIO(); Image.fromarray(np.clip(c,0,255).astype(np.uint8)).save(out,'JPEG',quality=92)
b=glb.trocar_bv(j,b,ii,out.getvalue()); glb.escrever(SAI,j,b); print('gravado',SAI)
