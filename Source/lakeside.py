import numpy as np,wave
from scipy.signal import butter,sosfilt
sr=22050
t=np.arange(sr*18)/sr
rng=np.random.default_rng(25)
wind=sosfilt(butter(2,[120,1800],fs=sr,btype='bandpass',output='sos'),rng.normal(size=len(t)))
a=.054*wind*(.5+.29*np.sin(t*2.094)+.19*np.sin(t*4.188+.74))
for start in [2,2.26,2.56,9,9.24,15]:
 x=np.clip(t-start,0,.156)
 a+=.022*np.sin(np.pi*x/.156)**2*np.sin(np.pi*2*(1920*x+2420*x*x+9*np.sin(40*x)))
a*=np.clip(np.minimum(t,18-t)*5,0,1)
with wave.open('lakeside.wav','wb') as f:
 f.setparams((1,2,sr,len(t),'NONE',''));f.writeframes((a*32767).astype('<i2').tobytes())
