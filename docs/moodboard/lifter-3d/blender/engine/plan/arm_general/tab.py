import json,sys
d=json.load(open(sys.argv[1] if len(sys.argv)>1 else 'ag.json')); B=['M04','F00','M44','M00','F44']
lifts=[]
for k in d:
    l=k.split('|')[0]
    if l not in lifts: lifts.append(l)
f=lambda k,key,fmt='%.1f': '/'.join(fmt%d[k+'|'+b][key] if key in d[k+'|'+b] else '-' for b in B)
ft=lambda k,key,fmt='%.1f': '/'.join(fmt%d[k+'|'+b]['today'][key] if 'today' in d[k+'|'+b] else '-' for b in B)
for l in lifts:
    print(l); print('  new  turn',f(l,'turn'),'fist',f(l,'fist','%.2f'),'jump',f(l,'jump','%.2f'),'head',f(l,'head','%.2f'),'chest',f(l,'chest','%.2f'),'legs',f(l,'legs','%.2f'),'exc',f(l,'excess'),'grip',f(l,'grip_err'))
    print('  up/hold/down','  '.join('%d/%d/%d'%(d[l+'|'+b]['n_up'],d[l+'|'+b]['hold'],d[l+'|'+b]['down']) for b in B),' el-fist',f(l,'elbow_over_fist'),'eltop',f(l,'elbow_top','%.0f'),'lever top',f(l,'lever_top','%.2f'),'width',' '.join('%.2f'%(d[l+'|'+b]['width'] or 0) for b in B),'xfac',' '.join('%.2f'%d[l+'|'+b]['info'].get('xfac',1) for b in B))
    if 'today' in d[l+'|M04']: print('  today turn',ft(l,'turn'),'fist',ft(l,'fist','%.2f'),'jump',ft(l,'jump','%.2f'),'head',ft(l,'head','%.2f'),'legs',ft(l,'legs','%.2f'),'el-fist',ft(l,'elbow_over_fist'),'grip',ft(l,'grip_err'),'| path diff',f(l,'path_diff'),'top',f(l,'top_diff'),'bottom',f(l,'bottom_diff'))
