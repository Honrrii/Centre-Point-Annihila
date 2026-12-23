"""Converts Real-ESRGAN's small network so it runs without PyTorch.

    python3 pipeline/horizon/onnx_from_pth.py realesr-general-x4v3.pth realesr-general-x4v3.onnx

The .pth is a release file of github.com/xinntao/Real-ESRGAN (BSD-3-Clause). Only
tensors are read from it: anything else in the file is refused.
"""
import zipfile,pickle,sys,numpy as np,onnx
from onnx import helper as h,numpy_helper as nh,TensorProto as T
z=zipfile.ZipFile(sys.argv[1]);root=z.namelist()[0].split('/')[0]
class S:
    def __init__(s,n):s.n=n
def rebuild(st,off,size,stride,*a):
    d=np.frombuffer(z.read(f'{root}/data/{st[2]}'),dtype=np.float16 if 'Half' in st[1] else np.float32)
    n=int(np.prod(size)) if size else 1
    return d[off:off+n].reshape(size).astype(np.float32)
class U(pickle.Unpickler):
    def find_class(s,m,n):
        if n=='_rebuild_tensor_v2':return rebuild
        if n=='OrderedDict':
            import collections;return collections.OrderedDict
        if n.endswith('Storage'):return n
        raise ValueError((m,n))
    def persistent_load(s,p):return p
d=U(z.open(f'{root}/data.pkl')).load();d=d.get('params',d)
ks=list(d);idx=sorted({int(k.split('.')[1]) for k in ks});print(len(idx),d[ks[0]].shape,d[ks[-1]].shape)
nodes=[];ini=[];x='x'
for i in idx:
    w=d[f'body.{i}.weight'];o=f'h{i}'
    if w.ndim==4:
        ini+=[nh.from_array(w,f'w{i}'),nh.from_array(d[f'body.{i}.bias'],f'b{i}')]
        nodes.append(h.make_node('Conv',[x,f'w{i}',f'b{i}'],[o],pads=[1]*4,kernel_shape=[3,3]))
    else:
        ini.append(nh.from_array(w.reshape(-1,1,1),f'w{i}'));nodes.append(h.make_node('PRelu',[x,f'w{i}'],[o]))
    x=o
ini.append(nh.from_array(np.array([1,1,4,4],np.float32),'sc'))
nodes+=[h.make_node('DepthToSpace',[x],['ps'],blocksize=4,mode='CRD'),h.make_node('Resize',['x','','sc'],['up'],mode='nearest',coordinate_transformation_mode='asymmetric',nearest_mode='floor'),h.make_node('Add',['ps','up'],['y'])]
g=h.make_graph(nodes,'g',[h.make_tensor_value_info('x',T.FLOAT,[1,3,None,None])],[h.make_tensor_value_info('y',T.FLOAT,[1,3,None,None])],ini)
m=h.make_model(g,opset_imports=[h.make_opsetid('',17)]);m.ir_version=9;onnx.save(m,sys.argv[2])
