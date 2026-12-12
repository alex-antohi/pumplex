exec(open('shoulders/handsearch.py').read().split('best = None')[0])
import itertools
res=[]
for sx, sz, fx, fz in itertools.product((70,90),(0,30,60,90),(0,),range(-120,121,20)):
    setp(sx, sz, fx, fz); g,h,ok,zc,yc=ev(); res.append((round(g,1),ok,round(zc),round(yc),(sx,sz,fx,fz)))
for r in sorted(res)[:12]: print('R',r)
setp(90,0,0,0); bpy.context.view_layer.update()
for k in ('fore_L','hand_L','fore_R'): w=world(k); print('W',k,w.min(0).round(1),w.max(0).round(1))
