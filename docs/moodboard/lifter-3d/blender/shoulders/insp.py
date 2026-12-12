import bpy
bpy.ops.wm.open_mainfile(filepath=r'lifter_lightdetail_L16_U2_F0.blend')
for o in bpy.data.objects:
    print(o.name,o.type,o.parent.name if o.parent else None,tuple(round(x,1) for x in o.location),tuple(round(x,2) for x in o.rotation_euler),o.data.name if o.data else '', len(o.data.vertices) if o.type=='MESH' else '')
    if o.type=='MESH':
        xs=[v.co.x for v in o.data.vertices];zs=[v.co.z for v in o.data.vertices]
        print('  x',min(xs),max(xs),'z',min(zs),max(zs), 'attrs',list(o.data.attributes.keys()))
