"""Leitura e escrita do GLB da Tripo (um buffer, uma malha) sem dependência fora numpy e PIL."""
import json, struct, numpy as np
TIPOS={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}
NCOMP={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def ler(p):
    b=open(p,'rb').read(); jl=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+jl])
    bl=struct.unpack('<I',b[20+jl:24+jl])[0]; return j, bytearray(b[28+jl:28+jl+bl])
def acc(j,binb,i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; dt=TIPOS[a['componentType']]; n=NCOMP[a['type']]
    off=bv.get('byteOffset',0)+a.get('byteOffset',0); st=bv.get('byteStride',0); isz=np.dtype(dt).itemsize*n
    if st and st!=isz: raise SystemExit('stride intercalado não tratado')
    return np.frombuffer(binb,dt,a['count']*n,off).reshape(a['count'],n).copy()
def gravar_acc(j,binb,i,arr):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]; off=bv.get('byteOffset',0)+a.get('byteOffset',0)
    d=np.ascontiguousarray(arr.astype(TIPOS[a['componentType']])).tobytes(); binb[off:off+len(d)]=d
    if 'min' in a: a['min']=arr.min(0).tolist(); a['max']=arr.max(0).tolist()
def escrever(p,j,binb):
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); binb=bytes(binb)+b'\0'*(-len(binb)%4)
    j['buffers'][0]['byteLength']=len(binb)
    js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    out=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(binb))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(binb),b'BIN\0')+binb
    open(p,'wb').write(out)
def trocar_bv(j,binb,i,dados):
    """Troca o conteúdo de um bufferView (tamanho novo) e empurra os seguintes."""
    bv=j['bufferViews'][i]; o=bv.get('byteOffset',0); velho=bv['byteLength']; pad=lambda n:n+(-n%4)
    delta=pad(len(dados))-pad(velho)
    novo=bytearray(binb[:o])+dados+b'\0'*(-len(dados)%4)+binb[o+pad(velho):]
    bv['byteLength']=len(dados)
    for k,x in enumerate(j['bufferViews']):
        if k!=i and x.get('byteOffset',0)>o: x['byteOffset']=x.get('byteOffset',0)+delta
    return novo
def compactar(j,binb):
    """Tira do buffer as bufferViews e accessors que nada mais usa."""
    usados=set()
    for m in j['meshes']:
        for p in m['primitives']:
            usados|=set(p['attributes'].values()); usados.add(p['indices']) if 'indices' in p else None
    for s in j.get('skins',[]):
        if 'inverseBindMatrices' in s: usados.add(s['inverseBindMatrices'])
    for a in j.get('animations',[]):
        for s in a['samplers']: usados|={s['input'],s['output']}
    mapa_a={v:i for i,v in enumerate(sorted(usados))}
    views={j['accessors'][i]['bufferView'] for i in usados}|{im['bufferView'] for im in j.get('images',[]) if 'bufferView' in im}
    mapa_v={}; novo=bytearray(); nv=[]
    for i in sorted(views):
        bv=dict(j['bufferViews'][i]); o=bv.get('byteOffset',0); d=binb[o:o+bv['byteLength']]
        novo+=b'\0'*(-len(novo)%4); bv['byteOffset']=len(novo); novo+=d; mapa_v[i]=len(nv); nv.append(bv)
    j['accessors']=[dict(j['accessors'][i],bufferView=mapa_v[j['accessors'][i]['bufferView']]) for i in sorted(usados)]
    j['bufferViews']=nv
    for im in j.get('images',[]):
        if 'bufferView' in im: im['bufferView']=mapa_v[im['bufferView']]
    for m in j['meshes']:
        for p in m['primitives']:
            p['attributes']={k:mapa_a[v] for k,v in p['attributes'].items()}
            if 'indices' in p: p['indices']=mapa_a[p['indices']]
    for s in j.get('skins',[]):
        if 'inverseBindMatrices' in s: s['inverseBindMatrices']=mapa_a[s['inverseBindMatrices']]
    for a in j.get('animations',[]):
        for s in a['samplers']: s['input']=mapa_a[s['input']]; s['output']=mapa_a[s['output']]
    return novo
