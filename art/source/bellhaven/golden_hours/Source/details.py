# carved surrounds, floating glass subdivided into sunlit panes
part('Joinery',(0,0,0))
for x,z,w,h in [(1.16,1.23,1.64,.79),(0,3.83,1.31,.84)]:
 r=w/2
 for side in (-1,1):
  box((x+side*(r+.045),-.226,z+h*.5),(.098,.119,h+.04),oak)
  box((x+side*(r+.045),-.246,z+h),(.167,.139,.107),light)
  beam((x+side*.45,-.1,z-.45),(x+side*.45,-.44,z-.04),.108,oak)
 for j in range(16):
  def pt(k):return(x+(r+.045)*cos(pi*k/16),-.226,z+h+(r+.045)*sin(pi*k/16))
  rod(pt(j),pt(j+1),.061,light,7)
 for i in [-1,1]:box((x,-.236,z+h+i*.24),(w-.106,.055,.038),oak)
for x in [-2.94,-.38,2.94]:
 for z in [.37,2.97,3.49]:
  box((x,-.122,z),(.284,.232,.115),iron)
  ball((x,-.246,z),.04,gold)
for x in [-2.6,-1.6,-.6,.6,1.6,2.6]:
 box((x,-.294,3.42),(.122,.546,.186),oak)
 beam((x,-.18,3.17),(x,-.498,3.46),.092,light)
for k in [-1,1]:
 for j in range(7):
  a=.24+.38*j
  rod((k*a,-.775,height(a)),(k*(a+.34),-.775,height(a+.34)),.023,gold,5)
 box((k*2.93,-.155,.19),(.343,.365,.37),stones[1])
# chimney soot and terracotta bands
for x in [-1.95,-1.49]:
 rod((x,3.86,7.191),(x,3.86,7.198),.145,'301e22',12)
 ring((x,3.86,6.84),.17,.026,light,True)
part('Door',(-2.15,0,.36))
for z in [.6,1.94]:
 poly([(-1.39,z-.104),(-1.21,z),(-1.39,z+.104)],-.112,.053,iron)
for i in range(6):
 x=-1.9+i*.16
 for z in [.79,1.69]:ball((x,-.105,z),.022,gold)
box((-1.04,-.113,1.07),(.095,.058,.135),iron)
ball((-1.04,-.15,1.09),.024,dark)
# narrow sculpted ridges
for i in range(8):
 for j in range(2):
  x=-1.5+(i-3.5)*.16+R.uniform(-.055,.055);z=R.uniform(.45,1.87)
  rod((x,-.09,z),(x+.005,-.09,z+.19),.0045,'e48143',4,.001)
part('Barrel',(2.52,-.57,0))
def barrel(x,y,z,h,r):
 for a,b,ra,rb in [(0,.49,.86,1),(.49,1,1,.86)]:
  rod((x,y,z+h*a),(x,y,z+h*b),r*ra,oak,14,r*rb)
 for t in [.09,.29,.74,.92]:
  w=r*(1-.28*abs(.5-t))+.008
  rod((x,y,z+h*t-.028),(x,y,z+h*t+.028),w,iron,14)
 for j in range(14):
  v=V((cos(tau*j/14),sin(tau*j/14),0))
  for t in [0,1]:
   rod(V((x,y,z+h*t))+v*r*.86,V((x,y,z+h*.49))+v*r,.009,light,4)
 ring((x,y,z+h),r*.848,.025,light,True,14)
barrel(2.52,-.57,0,.94,.354)
part('PorchGear',(4.48,0,0))
barrel(4.56,-.28,0,.53,.204)
for x in [3.81,4.09]:
 ball((x,-.35,.134),(.124,.242,.114),'743f2a')
 rod((x,-.258,.122),(x,-.258,.48),.105,oak,9,.114)
 rod((x,-.258,.478),(x,-.258,.492),.097,dark,9)
 ring((x,-.258,.47),.114,.015,light,True,9)
for i in range(4):ring((3.64,-.021,2.08),.209+i*.03,.023,rope,False,14)
for j in range(3):
 x=4.83+.19*j
 rod((x,.035,2.68),(x,.035,2.18-.13*j),.014,rope)
 ball((x,.035,2.24-.13*j),(.084,.084,.12),red)
 ring((x,.035,2.24-.13*j),.081,.01,cream,True,8)
# vegetation
green=['71952c','99ac39','437734','356039','b1bf42']
def leaf(p,v,size,c):
 v=V(v).normalized()*size; p=V(p)
 b=v.cross(V((.12,1,.12))).normalized()*size*.35
 geo([p,p+v*.44+b,p+v,p+v*.44-b,p+v*.42+V((0,-.034,.026)),p+v*.44+V((0,.012,0))],[(i,(i+1)%4,4) for i in range(4)]+[((i+1)%4,i,5) for i in range(4)],c)
def bloom(x,y,z,c):
 for j in range(6):
  a=j*pi/3
  ball((x+.068*cos(a),y,z+.068*sin(a)),(.052,.047,.06),c)
 ball((x,y-.044,z),.039,gold)
part('Vines',(0,0,0))
for x0,y0,z0,n in [(-2.86,-.29,3.59,31),(-2.58,-.33,3.46,8),(.45,-.62,1.34,9),(1.99,-.6,1.27,6),(-.64,-.56,3.99,10),(.61,-.56,3.87,7),(2.99,-.23,2.87,11),(5.69,-.2,2.66,6)]:
 last=V((x0,y0,z0))
 for i in range(n):
  v=V((x0+.08*sin(.64*i),y0-.034*cos(i),z0-i*.101))
  if i:rod(last,v,.017,'415325',5)
  for j in [-1,1]:leaf(v,(j*R.uniform(.22,1),R.uniform(-.32,.08),R.uniform(-1,.31)),R.uniform(.109,.243),pick(green))
  last=v
for x,y,z,w in [(1.16,-.36,1.13,1.94),(0,-.33,3.73,1.51)]:
 for i in range(20):
  u=x+R.uniform(-w*.47,w*.47);v=y+R.uniform(-.21,.12);h=z+R.uniform(.29,.68)
  rod((u,v,z+.17),(u,v,h),.008,'377139',4)
  leaf((u,v,h-.12),(R.uniform(-1,1),-.3,.52),.16,pick(green))
  bloom(u,v,h,pick(['f94522','ef4737','fffce4','ff9077']))
part('Shore',(0,0,0))
# plinth, staggered cobbles and embankment
box((.9,2,-.376),(10.2,8.48,.666),'947560')
for i in range(6):
 for j in range(19):
  x=-3.91+.533*j+.12*(i%2);y=-2.04+.345*i
  w=R.uniform(.462,.52);h=R.uniform(.292,.338)
  outline=[(-.5,-.31),(-.39,-.5),(.38,-.5),(.5,-.35),(.5,.32),(.38,.5),(-.39,.5),(-.5,.31)]
  loft(*[[(x+a*w*k,y+b*h*k,z) for a,b in outline] for z,k in [(-.06,1),(R.uniform(-.013,.002),.94)]],pick(stones+['c88056','af8970']))
for i in range(29):
 x=-4.11+i*.36
 ball((x,-2.23,-.234),(.28,.24,R.uniform(.22,.37)),pick(stones))
for i in range(23):
 y=-2.1+i*.37
 for x in [-4.14,5.98]:
  if x>0 and .58<y<2.72:continue
  ball((x,y,-.21),(.258,.297,R.uniform(.178,.34)),pick(stones))
part('Wildflowers',(0,0,0))
for x0,y0,n in [(-3.34,-.31,29),(.67,-.28,34),(5.6,-.54,23),(-3.74,-2.11,22),(4.76,-2.08,25),(2.46,-2.05,18)]:
 for i in range(n):
  x=x0+R.uniform(-.64,.64);y=y0+R.uniform(-.16,.16)
  for j in range(5):leaf((x,y,-.045),(R.uniform(-.82,.82),R.uniform(-.65,.65),1),R.uniform(.163,.428),pick(green))
  if i%6==0:
   h=R.uniform(.23,.41)
   rod((x,y,0),(x,y,h),.009,'487734',4)
   bloom(x,y,h,pick(['fffce4','ff7245','c899ea']))
part('Skiff',(8.57,-.31,-.43))
def hull(i,k):
 t=i/16
 return (6.77+3.6*t,-.36+k*.68*(sin(pi*t)**.72+.025),.125+.34*(2*t-1)**2)
for k in [-1,1]:
 for i in range(16):
  a,b=hull(i,k),hull(i+1,k)
  for j in range(4):
   def plank(pt,f):
    x,y,z=pt;return (x,-.36+(y+.36)*(1-.10*f),z-.128*f)
   loft(*[[(x,y+off,z) for x,y,z in [plank(a,j),plank(b,j),plank(b,j+1),plank(a,j+1)]] for off in [-.036,.036]],['b12d1e','db4529','a02c1b',oak][j])
  rod(a,b,.059,light,7)
  rod(plank(a,1),plank(b,1),.024,gold,5)
  if k==1:
   a1,b1=plank(a,3.4),plank(b,3.4)
   box(((a1[0]+b1[0])/2,-.36,-.226),(.228,max(.07,a1[1]+b1[1]+.72),.058),oak)
for x in [7.58,8.54,9.5]:box((x,-.36,.004),(.247,1.03,.082),light)
for x in [6.77,10.37]:rod((x,-.36,-.23),(x,-.36,.53),.071,oak)
rod((6.77,-.36,.44),(6.3,.71,.59),.026,rope)
rod((10.37,-.36,.44),(11.05,.71,.59),.026,rope)
part('Gables',(0,0,0))
for side in (-1,1):
 for j in range(11):
  a=.3*j;b=a+.3
  rod((side*a,-.671,height(a)-.145),(side*b,-.671,height(b)-.145),.049,dark,7)
 for y in [-.6,6.08]:
  rod((side*3.47,y,height(3.47)),(side*3.63,y,height(3.47)+.16),.125,light)
for y in [-.4,4.43]:
 for x in [3.63,5.93]:ball((x,y,3.45-.19*(x-3)),.066,gold)
for j in range(12):
 x=-2.66+.467*j;box((x,5.652,1.86),(.428,.077,1.58),pick([light,oak]))
for y in [1.12,2.61]:
 box((-3.03,y,1.97),(.144,1.09,1.34),oak)
 for j in range(3):
  for k in range(2):box((-3.121,y+.326*(j-1),1.97+.302*(k-.5)*2),(.05,.287,.533),glass)
 box((-3.13,y,1.24),(.29,1.31,.11),light)
