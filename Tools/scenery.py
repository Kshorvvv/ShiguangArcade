from math import sin,pi
from random import Random
from pathlib import Path
r=Random(2412)
lines=['''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1400 500" preserveAspectRatio="xMaxYMid slice">
<defs>
<linearGradient id="sky" x2=".08" y2="1"><stop stop-color="#121f44"/><stop offset=".33" stop-color="#4f6290"/><stop offset=".55" stop-color="#c68b92"/><stop offset=".71" stop-color="#ffc28f"/><stop offset="1" stop-color="#754a61"/></linearGradient>
<radialGradient id="halo"><stop stop-color="#ffd087" stop-opacity=".79"/><stop offset=".48" stop-color="#ffab6d" stop-opacity=".24"/><stop offset="1" stop-color="#ffa46a" stop-opacity="0"/></radialGradient>
<linearGradient id="sun" x2="0" y2="1"><stop stop-color="#fff3c3"/><stop offset="1" stop-color="#ffbd72"/></linearGradient>
<linearGradient id="lake" x2="0" y2="1"><stop stop-color="#ec9d86"/><stop offset="1" stop-color="#363554"/></linearGradient>
<path id="bird" d="M-9 -3 Q-3 -3 0 2 Q2 -4 10 -5 Q3 -2 0 5Z"/>
</defs>
<path fill="url(#sky)" d="M0 0H1400V500H0Z"/>
<circle cx="982" cy="222" r="335" fill="url(#halo)"/><circle cx="982" cy="222" r="106" fill="url(#sun)"/>
<circle cx="982" cy="222" r="121" fill="none" stroke="#ffdeaf" stroke-opacity=".38"/>
<path d="M803 84l191-58-184 60z" fill="#ffdeb2" opacity=".45"/>
''']
add=lines.append
for i in range(145):
 x=r.uniform(0,1400);y=r.uniform(0,195)
 if (x-982)**2+(y-222)**2>118**2:
  add(f'<circle fill="#ffe6c8" opacity="{r.uniform(.35,.9):.2f}" cx="{x:.1f}" cy="{y:.1f}" r="{r.uniform(.35,1.45):.2f}"/>')
for i in range(60):
 x=r.randint(45,1395);y=r.randint(159,308);w=r.randint(45,288);h=r.randint(1,8)
 add(f'<path fill="#ffcc9f" opacity="{r.uniform(.04,.2):.2f}" d="M{x} {y} q{w//4} -{h} {w} 0 q-{w//2} {h//3} -{w} 0"/>')
def ridge(pts,col,noise=5):
 def edge(a,b):
  if b[0]-a[0]<5:return [a]
  mid=((a[0]+b[0])//2,round((a[1]+b[1])/2+r.uniform(-1,1)*noise*(b[0]-a[0])**.38))
  return edge(a,mid)+edge(mid,b)
 pts2=sum([edge(a,b) for a,b in zip(pts,pts[1:])],[])+[pts[-1]]
 add(f'<polygon fill="{col}" points="'+' '.join(f'{x},{y}' for x,y in pts2+[(pts[-1][0],500),(pts[0][0],500)])+'"/>')
ridge([(0,172),(490,230),(728,194),(897,319),(986,276),(1030,301),(1162,202),(1400,256)],'#976979',3)
ridge([(0,252),(720,304),(815,241),(960,342),(1136,297),(1260,201),(1400,186)],'#655574',2.6)
ridge([(0,320),(582,178),(726,299),(866,332),(910,354),(1052,350),(1234,235),(1400,139)],'#414466',2.6)
add('<path fill="url(#lake)" d="M0 346H1400V500H0Z"/>')
for i in range(178):
 y=r.randint(348,497);x=int(r.gauss(971,22+(y-340)*.52));w=r.randint(4,69)
 add(f'<path stroke="#ffcf98" opacity="{r.uniform(.15,.68):.2f}" stroke-width="{r.uniform(.6,2.1):.1f}" d="M{x-w//2} {y}h{w}"/>')
for x,y,s in [(825,157,.92),(774,172,.58),(801,148,.67),(843,129,.53),(755,155,.43),(858,143,.55),(797,185,.5)]:
 add(f'<use href="#bird" transform="translate({x} {y}) scale({s})" fill="#392e4a"/>')
def tree(x,y,h,col):
 add(f'<path d="M{x} {y}l1 -{h}l3 {h}Z" fill="{col}"/>')
 for j in range(6):
  w=int(h*(.07+.026*j));Y=y-h+j*h//8
  add(f'<path d="M{x+1} {Y}l-{w} {h//4}l{w} -3l{w} 3Z" fill="{col}"/>')
for i in range(34):
 x=r.randrange(550,760);tree(x,407-int(.75*(750-x)),r.randrange(29,72),'#273358')

ridge([(0,125),(514,210),(692,337),(838,393),(867,413),(921,485),(945,500)],'#273358',2)
col='#1a2541'
ridge([(939,501),(1045,406),(1138,316),(1228,300),(1400,196)],col,3)
for i in range(40):
 x=r.randrange(1226,1410);tree(x,329-int(.66*(x-1226)),r.randrange(35,146),col)
for i in range(13):
 x=r.randrange(1050,1143);tree(x,423-(x-1050),r.randrange(24,62),col)
add('<g transform="translate(1179 313)" fill="#182239"><path d="M-54 0h108v22h-108Z"/></g><g transform="translate(1179 313)" fill="#182239">')
for i in range(4):
 w=55-8*i;y=-i*33;st=w*1.62
 add(f'<path d="M{-w} {y}v-38h{w*2}v38z"/>')
 for j in range(-3,4):
  add(f'<path fill="#ffc481" opacity="{r.uniform(.6,1):.2f}" d="M{j*w/4-2} {y-11}v-14h4v14Z"/>')
 add(f'<path d="M{-st} {y-48} q{st/4} 20 {st} -16 q{st*.75} 36 {st} 16 q-10 17 -24 17 h{-st*2+48}q-13 0 -24 -17Z"/>')
add('<path d="M-4 -152L0 -194 4 -152Z"/><circle cy="-169" r="3"/></g>')
ridge([(0,256),(487,363),(665,402),(805,427),(901,485),(960,500)],'#142039',1.7)
ridge([(980,500),(1174,408),(1400,289)],'#101b32',3.3)
for i in range(12):
 x=r.randrange(1290,1410);tree(x,442-int(.6*(x-1270)),r.randrange(46,171),'#101b32')
add('</svg>')
Path('Home/scene.svg').write_text(''.join(lines))
