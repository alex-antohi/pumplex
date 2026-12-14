import bpy,sys
for ob in bpy.data.objects:
    me=ob.data
    print('OBJ',ob.name,ob.type,'parent',ob.parent.name if ob.parent else None,'loc',tuple(round(x,2) for x in ob.matrix_world.translation),'rot',tuple(round(x,2) for x in ob.rotation_euler), 'scale',tuple(ob.scale), (len(me.vertices) if me and hasattr(me,'vertices') else ''), [m.name for m in me.materials] if me and hasattr(me,'materials') else '', list(me.color_attributes.keys()) if me and hasattr(me,'color_attributes') else '')
