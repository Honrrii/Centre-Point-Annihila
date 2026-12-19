import random,json,math
random.seed(614)
u=random.uniform
groups={}
def put(name,x,z,h=0,r=1,yaw=None):
 groups.setdefault(name,[]).append([round(v,4) for v in (x,h,z,r,u(0,6.28) if yaw==None else yaw)])
trees=['HoneyOak','RiverBirch','EmberMaple']
for i,(x,z) in enumerate([(-5.5,4),(5.3,1),(-5,-7),(5,-16),(-7.35,-19),(4.6,-26),(-12.8,-31),(-13,-43),(5.2,-47),(-6,-45),(-14.8,-11),(-14.8,-3)]):
 put(trees[i%3],x,z,0,1 if not i else u(.72,1.04))
 for j in range(20):
  a=u(0,6.28);d=u(.38,2.1)
  put('Chimecup' if j%5==0 else 'Sedge',x+d*math.cos(a),z+d*math.sin(a),0,u(.54,1.3))
for i in range(29):
 x=random.choice([-17,-23,-30]);put(trees[i%3],x,u(-53,13),{-17:1.6,-23:3.2,-30:4.8}[x],u(.72,1.5))
for i in range(12):put(trees[i%3],u(-17,4),u(-65,-53),0,u(.8,1.5))
for i in range(43):
 a=i*.146;put('Summit',math.cos(a)*131,math.sin(a)*131-22,-12,u(28,54))
for i in range(470):
 z=u(-29,11);x=1.5-.05*z if z>0 else (1.5+.1*z if z>-10 else .5+.15*(z+10))
 side=random.choice([-1,1])
 if side<0 and (-27<z<-21 or 1<z<8):continue
 px=x+side*u(2.21,2.67)
 if i%9==0:put('Bank',px+side*.36,z,-.08,u(.26,.57))
 if i%6==0:put('Chimecup',px,z,0,u(.47,.88))
 for j in range(4):put('Sedge',px+side*u(0,1.68),z+u(-.28,.28),0,u(.3,1))
 if i%3==0:put('Litter',x+side*u(.85,2.15),z,.049+min(3,max(0,int(-z/10)+1))*.008,u(.56,1.14))
for i in range(106):
 z=-52+i*.61
 if -39<z<-33:continue
 put('Bank',7.15,z,-.17,u(.72,1.35))
 if i%3==0:put('Rush',7.74,z,-.68,u(.7,1.1))
for i in range(23):put('Bank',-15.8,10-i*2.65,0,u(1.4,2.35))
put('Skiff',10,-33.3,-.55,1,0)
json.dump(groups,open('game/world/bellhaven/grove.json','w'))
