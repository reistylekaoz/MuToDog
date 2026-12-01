import numpy as np
P0=np.array([792,462.]); T0=np.array([99,56.])
def M(thd=42,s=2.75,k=0.6,flip=-1):
    th=np.radians(thd); c,si=np.cos(th),np.sin(th)
    return np.diag([1,k])@np.array([[c,-si],[si,c]])@np.diag([1,flip])*s
def tela_p_tile(A,pts): return T0+(np.linalg.inv(A)@(np.asarray(pts,float)-P0).T).T
def tile_p_tela(A,pts): return P0+(A@(np.asarray(pts,float)-T0).T).T
