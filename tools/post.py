"""Original Cloud Post sprites. Run from project root with Python and Pillow."""
from PIL import Image,ImageDraw
from random import Random
from math import sin,cos,pi
rng=Random(360)
rr=rng.randrange
pick=rng.choice
def canvas(w,h):
 global im,d
 im=Image.new('RGBA',(w,h))
 d=ImageDraw.Draw(im)
def box(x,y,w,h,c):
 if w<=0 or h<=0:return
 d.rectangle((x,y,x+w-1,y+h-1),'#'+c)
def disk(x,y,r,c,ry=None):
 if ry is None:ry=r
 d.ellipse((x-r,y-ry,x+r,y+ry),'#'+c)
def line(c,*pts):
 d.line(pts,'#'+c)
def poly(c,*pts):
 d.polygon(pts,'#'+c)
def save(name):im.save('art/'+name+'.png')
ink='332947';lit='fff1c5';gold='ffbf59';red='dc5047'
canvas(320,180)
# The sea of clouds
for i,c in enumerate('6969ac 7979be 9085c9 a591cb b999ca cea0c4 e7a8b8 fab4aa ffc39e ffd399 ffdea5'.split()):
 box(0,i*9,320,100,c)
 for j in range(44):box(rr(320),i*9-rr(1,4),rr(1,19),1,c)
for r,c in [(29,'ffbb99'),(25,'ffce98'),(22,'ffe59e'),(20,'fff6cb')]:disk(207,68,r,c)
for j in range(53):
 x,y=rr(320),rr(6,75)
 box(x,y,1,1,lit)
 if j%8==0:box(x-1,y,3,1,lit);box(x,y-1,1,3,lit)
def cloud(x,y,size,colors):
 blobs=[(x,y,size)]
 for s in [-1,1]:
  for i in range(1,5):
   blobs.append((x+s*int(size*i*.66),y+int(size*i*.19),max(2,int(size*(1-i*.17)))))
 for off,c in zip([0,2,5,9],colors):
  for a,b,r in blobs:disk(a,b+off,r,c,int(r*.75))
  box(x-2*size,y+off,4*size,size,c)
 for i in range(size):
  a,b=x+rr(-size*3,size*3),y+rr(0,size)
  box(a,b,rr(2,11),1,pick(colors[1:]))
for x,y,r in [(8,57,22),(60,71,11),(123,82,8),(272,56,16),(310,30,16),(164,91,21),(78,93,20),(244,89,21)]:
 cloud(x,y,r,['fff1c2','ffdbad','ffbeaa','f4acb0'])
# Floating islands with distant postal spires
def island(x,y,r,c,shade):
 poly(shade,(x-r,y),(x+r,y),(x+r//2,y+6),(x-2,y+r),(x-r+2,y+5))
 disk(x,y,r,c,3)
 for i in range(-r+2,r-1,3):
  h=rr(2,10)
  box(x+i,y-h,3,h,c)
  poly(c,(x+i-1,y-h),(x+i+1,y-h-4),(x+i+3,y-h))
 for dx,h in [(0,r+6),(-r//2,r)]:
  box(x+dx-2,y-h,5,h,c)
  poly(c,(x+dx-4,y-h),(x+dx,y-h-10),(x+dx+4,y-h))
  box(x+dx,y-h-12,1,4,c)
  for j in range(2):box(x+dx,y-h+2+j*5,1,2,'ffd4ae')
for a,b,r in [(55,88,14),(139,97,6),(232,84,7),(303,68,10)]:island(a,b,r,'bd8eae','a982a9')
for x,y,r in [(15,94,28),(105,108,24),(192,111,21),(288,103,28),(70,130,34),(150,142,35),(6,128,27)]:
 cloud(x,y,r,['fff0c2','ffd3ad','f1b2b3','d393ae'])
for x,y,r in [(2,125,24),(44,139,24),(114,157,22),(262,114,21)]:
 cloud(x,y,r,['e29fae','cc8ba7','a67da4','906e99'])
for x,y in [(72,55),(80,52),(88,56),(170,77),(177,75)]:
 line('976583',(x-3,y-1),(x-1,y),(x,y+1),(x+1,y),(x+3,y-1))
save('sky')
canvas(320,180)
# Timber, terracotta, brass and ivy
def beam(x,y,w,h):
 box(x,y,w,h,ink);box(x+1,y+1,w-2,h-2,'985052');box(x+1,y+1,w-2,1,'ef9258')
def bricks(x,y,w,h):
 box(x,y,w,h,'553753')
 for j in range(0,h,5):
  for i in range(-5 if j%2 else 0,w,10):
   l=max(0,i);ww=min(w,i+9)-l
   if ww<1:continue
   box(x+l,y+j,ww,4,pick(['92505d','85495c','714260','a3565c']))
   box(x+l,y+j,ww,1,'bc6960')
def lamp(x,y):
 box(x-1,y-9,3,10,ink);box(x-3,y-13,7,8,ink)
 box(x-2,y-12,5,5,gold);box(x-1,y-12,3,4,lit)
 box(x-4,y-14,9,2,ink);box(x-2,y-16,5,2,'824451');box(x,y-17,1,2,gold)
def ivy(x,y,n):
 for j in range(n):
  x+=rr(-1,2);y+=2
  box(x,y-2,1,4,'304151')
  a=x+pick([-2,1])
  box(a,y,3,3,'28484d');box(a,y,2,2,pick(['5d9462','87a951','408069']))
  if j%3==0:box(a,y,1,1,'d3d567')
def fence(x,y,w):
 for i in range(x,x+w,8):
  box(i,y-9,2,9,'684057');box(i,y-10,2,1,gold)
 box(x,y-7,w,2,'854451');box(x,y-7,w,1,'ce7755')
def flora(x,y,w):
 for i in range(0,w,2):
  a=x+i;b=y-rr(1,6)
  disk(a,b,rr(2,5),'29434a');disk(a,b-2,rr(1,3),pick(['447958','8fa949','5d9659']))
  if i%6==0:
   disk(a,b-4,1,pick([lit,gold,'fd7862']));box(a,b-4,1,1,'f28a41')
def window(x,y,w,h):
 box(x-1,y-1,w+2,h+2,ink);box(x,y,w,h,'8d474c')
 box(x+1,y+1,w-2,h-2,'ffad46');box(x+1,y+1,w-2,h//2,lit)
 box(x+w//2,y,1,h,'95504a');box(x,y+h//2,w,1,'95504a')
 beam(x-2,y+h,w+4,3)
def roof(x,y,w,h):
 for j in range(h):
  dx=int((1-j/h)*w/2)
  box(x+dx,y+j,w-2*dx,1,ink)
  if j>2:box(x+dx+2,y+j,w-2*dx-4,1,['aa3f50','de4a45','ea5d41','ff8851'][j%4])
  if j>5:box(x+w//2,y+j,w//2-dx-2,1,['6a3551','96374c','b14450','d04b49'][j%4])
 beam(x-1,y+h,w+2,4)
def mail(x,y):
 box(x,y,13,9,ink);box(x+1,y+1,11,7,lit)
 line('b06055',(x+1,y+1),(x+6,y+5),(x+11,y+1))
 box(x+5,y+4,3,2,red)
# Post office
fence(198,102,122)
bricks(270,51,50,51)
box(291,32,7,25,ink);bricks(292,32,5,22);beam(289,30,11,4)
roof(258,29,72,29)
for i in [270,304,316]:beam(i,61,4,41)
for i in [277,294,310]:window(i,65,9,10)
beam(267,78,53,4)
for i in range(11):
 x=267+i*5
 box(x,81,5,6,red if i%2==0 else lit);disk(x+2,86,2,'ac3c46' if i%2==0 else 'e79558')
window(276,90,12,9)
box(294,88,10,14,ink);box(295,89,8,13,'643853');box(296,90,6,5,gold);box(301,97,1,1,lit)
bricks(245,53,24,49)
beam(244,55,4,47);beam(265,55,4,47)
box(248,51,17,21,'f4ac64')
for r,c in [(9,ink),(8,'a24d45'),(7,gold),(6,lit)]:disk(256,62,r,c)
for i in range(12):
 box(round(256+5*cos(i*pi/6)),round(62+5*sin(i*pi/6)),1,1,ink)
line(ink,(253,60),(256,62),(258,58))
roof(240,23,33,26)
box(256,16,1,10,ink);disk(256,16,1,gold)
beam(241,72,31,4);window(251,80,11,16)
mail(279,47)
for x in [242,267,313]:ivy(x,75,rr(4,10))
flora(301,101,19);flora(231,101,14)
lamp(224,102)
# left overlook
fence(0,138,86)
beam(24,79,4,59);beam(20,82,24,4)
for x in [32,40]:box(x,86,1,6,ink)
beam(28,91,17,13);mail(30,93)
lamp(26,82)
flora(0,138,58);flora(74,138,14)
for x,y in [(6,119),(15,125),(47,128)]:
 beam(x,y,14,12);box(x+2,y+2,10,8,'c56e49');line('f6aa57',(x+2,y+9),(x+11,y+2))
# Arch viaduct
for x,y,w in [(0,138,192),(192,102,128)]:
 bricks(x,y,w,180-y)
 for i in range(x+5,x+w-25,32):
  disk(i+12,y+26,12,ink);box(i,y+26,25,54,ink)
  disk(i+12,y+27,10,'65405c');box(i+2,y+27,21,60,'65405c')
  disk(i+12,y+29,10,'392d49');box(i+2,y+29,21,60,'392d49')
  for j in range(8):
   a=pi+j*pi/7
   box(i+11+round(13*cos(a)),y+25+round(13*sin(a)),3,3,'c4775f')
  beam(i-5,y+23,7,4);beam(i-4,y+27,5,50)
 box(x,y,w,10,ink)
 for i in range(x,x+w,16):
  box(i,y+1,15,4,pick(['e79750','d97549','f5ac5d']));box(i+1,y+2,13,1,'ffca71')
  box(i+2,y+4,1,1,ink);box(i+13,y+4,1,1,ink)
 box(x,y,w,1,lit);box(x,y+6,w,2,'a0504a')
 for i in range(x,x+w,32):
  beam(i,y+4,5,8);box(i+1,y+5,3,5,gold);box(i+2,y+6,1,2,ink)
  if i>x or x==0:
   for a in range(4):ivy(i+rr(-4,5),y+8,rr(2,13))
beam(192,110,5,30)
for y in [114,121,128]:
 line(gold,(193,y+2),(195,y),(197,y+2))
for x,y in [(211,102),(95,138)]:flora(x,y,7)
save('station')
# Six rows of courier animation
for side in range(2):
 canvas(144,144)
 main,shadow,hi=[('f05245','a13248','ff9451'),('4979ed','363e98','80dffe')][side]
 for row,count in enumerate([4,6,4,2,2,3]):
  for j in range(count):
   x=j*24+12;y=row*24+12
   bob=int((row==0 and j==2) or (row==1 and j%3==0) or (row==2 and j==3))
   step=[-2,-1,0,2,1,0][j] if row==1 else 0
   for a in [-1,1]:
    xx=x+a*(3+step)
    box(xx-1,y+4,4,2,ink);box(xx,y+4,2,1,shadow)
   y+=bob
   for a in [-1,1]:
    if side:
     xx=x+3*a
     box(xx-1,y-10,4,6,ink);box(xx,y-9,2,5,hi)
   if not side:
    line(ink,(x-2,y-5),(x-5,y-10),(x-7,y-10),(x-6,y-7),(x-2,y-5))
    line(gold,(x-3,y-6),(x-6,y-9),(x-5,y-7))
    box(x-9,y+2-j%2,6,2,red);box(x-10,y+1-j%2,3,2,gold)
   disk(x,y-1,6,ink);disk(x,y-1,5,shadow);disk(x,y-2,5,ink)
   disk(x,y-2,4,main);box(x-4,y-4,9,6,main)
   box(x-3,y-5,7,1,hi);box(x-4,y-4,2,1,hi)
   box(x-5,y-2,12,2,ink);box(x-4,y-2,10,1,hi)
   box(x-3,y-1,8,4,lit);box(x-2,y+3,6,1,'ffbf8f')
   for a in [-1,3]:box(x+a,y,1,1 if row==3 or (row==0 and j==3) else 2,ink)
   box(x-3,y+2,2,1,'f6876d');box(x+4,y+2,1,1,'f6876d')
   box(x-3,y+4,6,1,main);box(x,y-4,2,2,gold)
   if side:
    box(x-7,y,4,5,ink);box(x-6,y+1,2,3,'d18651');box(x-6,y+2,2,1,gold)
   if row in (2,4,5):
    box(x+5,y-1,3,3,ink);box(x+6,y,1,1,lit)
   if row==5:
    for k in range(3):box(x-8-j,y-4+k*3,2,1,hi)
 save(['ember','mist'][side])
# Flat training promenade and the two ends of the practice viaduct.
station=Image.open('art/station.png')
for practice in (False,True):
 canvas(320,180)
 y=102 if practice else 127
 im.alpha_composite(station.crop((0,0,132,180)),(0,y-138))
 im.alpha_composite(station.crop((205,0,320,180)),(205,y-102))
 for x in range(132,205 if not practice else 135,32):
  w=min(32,(135 if practice else 205)-x)
  im.alpha_composite(station.crop((96,138,96+w,180)),(x,y))
 if not practice:
  for x in range(0,205,32):
   im.alpha_composite(station.crop((96,150,96+min(32,205-x),178)),(x,164))
 else:
  for x in range(0,135,32):
   im.alpha_composite(station.crop((96,150,96+min(32,135-x),178)),(x,143))
  for x in [131,205]:
   beam(x,y,4,78)
   ivy(x,y+2,10)
 save('ravine' if practice else 'school')
# Cupid with feathered wings, curls, halo, messenger sash and heart arrow.
canvas(48*8,48)
for f in range(8):
 x,y=24+48*f,23
 for a in [-1,1]:
  lift=[-5,-2,1,3,4,3,1,-2][f]
  for j in [2,1,0]:
   u=x+a*(20-j*2);v=y-2+lift+j*4
   for border,c in [(1,ink),(0,'fff9de')]:
    poly(c,(x+a*5,y+2+j),(u+a*border,v-2-border),(u+a*border,v+2+border),(x+a*10,y+9+border))
   line('bdb8e6',(u,v+2),(x+a*11,y+6+j))
 for a in [-1,1]:
  disk(x+a*3,y+11,2,ink,3);disk(x+a*3,y+11,1,'fda678',2)
 disk(x,y+7,7,ink,6);disk(x,y+7,6,'fff4cd',5)
 line('b84c43',(x-5,y+5),(x+3,y+12))
 box(x+1,y+9,7,5,ink);box(x+2,y+10,5,3,'cb6248');box(x+4,y+11,1,1,gold)
 disk(x,y-2,10,ink,9);disk(x,y-2,9,'df6d3d',8)
 disk(x,y,8,'ffbb8b',6);disk(x,y-1,8,lit,6)
 for dx,dy in [(-8,-4),(-6,-7),(-2,-8),(3,-8),(7,-6),(8,-4),(-2,-5),(2,-6)]:
  disk(x+dx,y+dy,3,'a74d45');disk(x+dx,y+dy-1,3,gold)
  box(x+dx-1,y+dy-3,3,1,lit)
 for a in [-1,1]:
  box(x+3*a-1,y-1,2,1 if f==6 else 3,ink)
  box(x+6*a-1,y+2,3,1,'ff9070')
  disk(x+a*7,y+7,2,ink);disk(x+a*7,y+7,1,lit)
 box(x-1,y+3,2,1 if f%3 else 2,'b34644')
 for r,c in [(9,ink),(8,gold),(6,'00000000')]:disk(x,y-16,r,c,r-5)
 box(x-4,y-19,5,1,lit)
 line(ink,(x-14,y+14),(x+13,y+6))
 line('e68a47',(x-14,y+13),(x+13,y+5))
 for i in [0,1]:box(x-14+i*2,y+11-i,1,5,red)
 for k,c in [(1,ink),(0,'fa4c58')]:
  for a in [-1,1]:disk(x+13+a*2,y+4,2+k,c)
  poly(c,(x+9-k,y+5),(x+17+k,y+5),(x+13,y+10+k))
 box(x+10,y+3,2,1,lit)
save('cupid')
