import bpy, numpy as np
bpy.ops.wm.open_mainfile(filepath=r'lifter_lightdetail_L16_U2_F0.blend')
o=bpy.data.objects['M04_torso']; me=o.data
v=np.array([tuple(x.co) for x in me.vertices]); print(len(v), len(me.polygons))
for z in np.arange(-84,-47):
    m=(v[:,2]>=z-0.01)&(v[:,2]<=z+1.01)&True
    s=v[m]
    print(z, round(s[:,0].min(),1), round(s[:,0].max(),1), 'y', round(s[:,1].min(),1), round(s[:,1].max(),1))
# normals sample
print(me.has_custom_normals, sorted(set(np.round(v[:,0]*2)%2)))
