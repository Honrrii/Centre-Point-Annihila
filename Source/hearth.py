import bmesh,json
src=open("Source/build.py").read()
exec(src.split("part('Shell'")[0])
teal='207984';wine='97342a';pine='537547'
def table(x,y,w,d):
 box((x,y,.88),(w,d,.11),light)
 for i in [-1,1]:
  for j in [-1,1]:box((x+i*(w/2-.11),y+j*(d/2-.11),.43),(.12,.12,.86),oak)
def bottle(x,y,z,c):
 rod((x,y,z),(x,y,z+.23),.085,c,10,.064);rod((x,y,z+.23),(x,y,z+.33),.035,c);rod((x,y,z+.31),(x,y,z+.35),.038,rope)
def candle(x,y,z):
 rod((x,y,z),(x,y,z+.19),.046,cream);ball((x,y,z+.24),(.031,.031,.076),glass)
for level in range(2):
 part(['Hearth','Loft'][level],(0,0,0))
 for i in range(24):box((-3.8333+i/3,0,-.06),(.331,8,.12),pick([light,oak,'a96438']))
 for k in [-1,1]:
  box((k*4.1,0,1.8),(.2,8,3.6),cream)
  box((0,k*4.1,1.8),(8,.2,3.6),cream)
  for j in range(-4,5,2):
   box((k*3.94,j,1.8),(.17,.17,3.6),oak)
   box((j,k*3.94,1.8),(.17,.17,3.6),oak)
  for z in [.14,3.24]:
   box((k*3.94,0,z),(.18,8,.24),dark);box((0,k*3.94,z),(8,.18,.24),dark)
 for j in range(-3,4,2):box((0,j,3.39),(8,.21,.27),oak)
 box((0,0,3.65),(8,8,.12),dark)
 for x in ([-2.8,2.8] if level else [-2.8]):
  box((x,3.83,1.97),(1.68,.11,1.88),dark)
  for a in [-1,1]:
   for b in [-1,1]:box((x+.37*a,3.76,1.97+.412*b),(.68,.06,.75),'ffda71')
   box((x+.8*a,3.59,2.07),(.17,.18,1.84),teal)
  box((x,3.61,1.04),(1.87,.43,.1),light)
  candle(x+.54,3.53,1.09)
 for j,c in enumerate([wine,rope,teal,cream,teal]):
  box((0,0,.014+j*.004),(3.6-j*.18,3.24-j*.18,.014),c)
 for a in [-1,1]:
  for i in range(9):box((a*1.29,i*.26-1.04,.044),(.15,.15,.012),gold,Matrix.Rotation(pi/4,3,'Z'))
 if not level:
  box((0,-3.92,1.21),(1.55,.14,2.42),wine)
  for z in [.32,2.1]:box((0,-3.824,z),(1.5,.08,.113),iron)
  ball((.55,-3.77,1.14),.087,gold)
  for j in range(11):
   box((3.12,-.75+j*.307,.137*j+.079),(1.37,.328,.157),light)
   box((3.12,-.75+j*.307,.07*j), (1.32,.3,.14*j+.02),oak)
  beam((2.42,-.92,1.01),(2.42,2.36,2.41),.107,oak)
  for j in range(0,11,2):box((2.42,-.75+j*.307,.137*j+.53),(.09,.09,.98),dark)
  for j in range(8):
   for k in [-1,1]:box((k*.99,3.4,.14+j*.28),(.49,.99,.265),pick(stones))
  box((0,3.79,1.1),(1.52,.25,2.2),iron)
  box((0,3.31,2.18),(2.78,1.29,.19),oak)
  box((0,3.34,.09),(2.72,1.55,.18),pick(stones))
  for j in range(4):box((0,3.46,2.42+j*.33),(1.87,.97,.31),pick(stones))
  for j in range(7):
   x=(j-3)*.183;rod((x,3.2,.2),(x+.08,3.2,R.uniform(.49,1.16)),.139,glass,6,.012)
   rod((x-.14,2.89,.22),(x+.17,3.07,.32),.075,dark)
  candle(-1,2.89,2.3);candle(.92,2.89,2.3)
  table(-1.53,.42,1.94,1.16)
  for x in [-2,-1.62]:
   ball((x,.55,1.06),(.23,.165,.14),'e09239')
  rod((-1.02,.28,.931),(-1.02,.28,1.09),.113,teal,12,.215)
  rod((-1.02,.28,1.09),(-1.02,.28,1.102),.195,'c45527',16)
  bottle(-1.12,.79,.94,pine);candle(-2.24,.13,.94)
  for z in [1,1.55,2.1]:
   box((-3.69,.52,z),(.61,3.24,.087),oak)
   for j in range(8):bottle(-3.57,j*.37-.77,z+.046,pick([pine,teal,wine]))
  table(-2.76,-3.37,2,.9)
  for j in range(5):ring((-2.92,-3.38,.968+j*.047),.28,.029,rope,True)
  for j in range(8):
   y=3.3; x=-3.71+.22*j
   rod((x,y,3.28),(x,y,2.89),.012,rope)
   ball((x,y,2.78),(.086,.08,.18),pick([pine,cream,wine]))
  ball((1.91,3.14,.15),(.59,.44,.17),teal)
 else:
  box((0,-3.91,1.23),(1.59,.14,2.46),teal);ring((0,-3.8,1.24),.127,.031,gold)
  table(-2.76,3.14,2.12,1.11)
  box((-2.64,3.07,.96),(.97,.63,.058),wine)
  for k in [-1,1]:
   box((-2.64+k*.227,3.07,1),(.436,.565,.029),cream)
   for j in range(5):box((-2.64+k*.225,2.91+j*.077,1.019),(.29,.016,.005),oak)
  candle(-3.55,2.9,.94);bottle(-1.99,3.46,.94,teal)
  box((2.73,1.21,.35),(1.91,3.38,.7),oak)
  box((2.73,1.21,.81),(1.97,3.36,.25),teal)
  for j in range(4):box((2.73,-.27+.09*j,.94),(1.98,.045,.026),rope)
  for x in [2.31,3.14]:ball((x,2.39,.99),(.46,.38,.145),cream)
  box((2.7,-2.42,.46),(1.68,.91,.92),light)
  for x in [2.16,3.24]:box((x,-2.42,.46),(.13,.96,1),iron)
  box((2.7,-2.91,.59),(.24,.09,.23),gold)
  box((0,3.83,1.96),(1.47,.1,1.61),gold);box((0,3.74,1.96),(1.31,.1,1.46),teal)
  for x in [-.29,.29]:
   ball((x,3.68,1.78),(.28,.04,.4),wine);ball((x,3.62,2.18),(.19,.04,.23),rope)
exec(open('Source/maps.py').read())
exec('objs=[]'+src.split('objs=[]')[1].split("export('Standalone")[0])
export('game/assets/bellhaven/hearth')
