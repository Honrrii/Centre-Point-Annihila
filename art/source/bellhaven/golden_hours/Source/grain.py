"""Procedurally synthesize material maps from analytic grain and multiscale noise."""
import numpy as n
from scipy.ndimage import zoom, gaussian_filter
from PIL import Image
rng=n.random.default_rng(107)
N=1024
y,x=n.mgrid[:N,:N]/N
def noise(a,b=None):
 b=b or a
 return zoom(rng.normal(size=(a,b)),(N/a,N/b),order=1)
def fract():
 return sum(noise(2**i)*.77**(i-3) for i in range(3,10))
f=fract()
t=y+.008*noise(6)+.003*noise(14)
for a,b in [(.28,.32),(.76,.76),(.58,.12)]:
 r=((x-a)**2*.3+(y-b)**2)
 t+=1.5*(y-b)*n.exp(-r/.002)
phase=2*n.pi*(34*t+noise(40,6)*.2)
wood=.24*noise(72,7)+.17*noise(192,11)+.11*f-.51*n.maximum(0,n.cos(phase))**7+.11*n.sin(phase*2)
stone=.135*f+.095*noise(420)-.35*(noise(110)>1.48)
roof=.17*noise(37,8)+.09*f+.04*noise(150,20)-.45*(x**5)
plaster=.12*fract()+.1*noise(512)
# Broken growth rings, split grain, mineral seams and dry-brush edges
wood+=.14*n.floor(noise(65,5)*2)/2-.52*(noise(320,9)>1.22)
for a,b in [(.28,.32),(.76,.76),(.58,.12)]:
 q=n.sqrt(((x-a)*.48)**2+(y-b)**2)
 wood-=n.exp(-q*60)*(.85+.68*n.cos(620*q))
vein=noise(6)+.23*noise(19)+.06*noise(80)
stone+=.14*n.round(noise(18)*2)-.44*n.exp(-abs(vein)*32)+.15*n.exp(-abs(vein-.05)*30)
roof+=.18*n.round(noise(25,7)*2)+.15*(noise(95,18)>.76)
plaster+=.11*n.round(noise(30,12)*2)-.32*(noise(155)>1.35)
field=n.block([[wood,stone],[roof,plaster]])
a=n.clip(196+field*87,65,255)
rgb=n.stack([a+7*field,a,a-11*field],axis=2)
lichen=n.clip((vein+.3*f-1.07)*1.7,0,1)
rgb[:N,N:]*=1-lichen[:,:,None]*n.array([.36,.18,.48])
rgb[N:,:N]*=1-n.clip(noise(12)+.3*f-.7,0,1)[:,:,None]*n.array([.29,.09,.03])
gy,gx=n.gradient(gaussian_filter(field,1.05))
vec=n.stack([-gx*2.9,gy*2.9,n.ones_like(gx)],axis=2)
norm=127.5*(1+vec/n.linalg.norm(vec,axis=2,keepdims=True))
rough=n.clip(190-field*63,92,243)
for name,v in [('Pigment',rgb),('Relief',norm),('Roughness',rough)]:
 Image.fromarray(n.clip(n.round(v/3)*3,0,255).astype('uint8')).save('Textures/'+name+'.png')
