import os
src=open('Source/build.py').read()
exec(src.split('objs=[]')[0])
for key in ['Jetty','Skiff']:parts.pop(key)
for i in range(2):
 part(['Bakery','Florist'][i],(0,0,0))
 for j in range(13):
  x=(j-6)*.2
  box((x,0,.51),(.193,.96,.96),pick([light,oak,'a96438']))
 for z in [.16,.82,1.02]:box((0,0,z),(2.66,1.02,.105),dark if z<1 else light)
 for x in [-1.2,1.2]:
  box((x,.4,1.45),(.13,.13,2.9),oak)
  beam((x,.4,2),(x,-.81,2.52),.087,light)
  for z in [1.2,2,2.1]:box((x,.4,z),(.17,.17,.045),gold)
 for j in range(11):
  x=(j-5)*.28;c=([['176673','3f9e99'],['76385b','ac5775']][i])[j%2]
  box((x,-.2,2.655),(.279,1.88,.055),c,Matrix.Rotation(.276,3,'X'))
  poly([(x-.139,2.4),(x-.139,2.22),(x,2.14),(x+.139,2.22),(x+.139,2.4)],-1.11,.04,c)
  ball((x,-1.11,2.14),.028,gold)
 box((0,-1.11,2.408),(3.14,.06,.055),rope)
 for j in range(5):
  x=(j-2)*.46
  if i:
   rod((x,0,1.06),(x,0,1.36),.12,'b54a31',10,.18)
   for k in range(8):
    a=k*2.4;p=V((x+.17*cos(a),.18*sin(a),R.uniform(1.49,1.75)))
    rod((x,0,1.29),p,.015,'507537',5)
    for l in range(5):ball(p+V((.052*cos(l*1.257),-.02,.052*sin(l*1.257))),.041,['e64149','f1a032','ffefe2','af71bc','f25845'][j])
    ball(p+V((0,-.056,0)),.037,gold)
  else:
   for y,z in [(-.24,1.16),(.17,1.16),(0,1.3)]:
    ball((x,y,z),(.206,.19,.119),'db8136')
    for a in [-.09,0,.09]:beam((x+a-.03,y-.08,z+.084),(x+a+.03,y+.07,z+.108),.024,cream)
part('Boardwalk',(0,0,0))
for j in range(60):
 x=6+(j+.5)/3
 box((x,36,-.047),(.329,3,.099),pick([light,oak,'a96438']))
 for y in [34.86,37.14]:rod((x,y,0),(x,y,.009),.019,iron,6)
for x in range(8,27,3):
 for y in [34.6,37.4]:
  rod((x,y,-1.1),(x,y,.55),.16,oak,10)
  for z in [.26,.32,.38]:rod((x,y,z),(x,y,z+.052),.18,rope,12)
exec('objs=[]'+src.split('objs=[]')[1].split("export('Standalone")[0])
for o in objs:
 if o.name in ['Bakery','Florist']:o.location=(-9.5,40,.08) if o.name=='Bakery' else (2.5,40.5,.08)
 elif o.name!='Boardwalk':
  o.location=V((-9,24,0))+Matrix.Rotation(pi/2,3,'Z')@(o.location*.8)
  o.rotation_euler.z=pi/2;o.scale=(.8,)*3
export('game/assets/bellhaven/market_art')
