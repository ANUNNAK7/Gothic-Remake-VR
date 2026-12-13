"""Use the actual quantized cap stream shared by both exposed sides."""
import collections
import numpy as np
from test_prepared_parts import ASSETS, decode

for model in ("SK_OC_VLK_Digger03_503", "SK_NC_BAU_Jan_942", "SK_OC_WOC_Velaya_108_02"):
    for zone in ("head", "neck_01", "upperarm_l", "lowerarm_r", "thigh_l", "calf_r"):
        rings = collections.defaultdict(list)
        folds = 0
        for _, cap, vertices, faces in decode(ASSETS / f"{model}__{zone}.gpart"):
            if cap:
                triangles = vertices[faces, :3].astype(float) * .01
                assert np.array_equal(faces.ravel(), np.arange(len(vertices)))
                for c in np.unique(triangles[:,0],axis=0):
                    sub=triangles[(triangles[:,0]==c).all(1)]
                    normals=np.cross(sub[:,1]-c,sub[:,2]-c)
                    axis=normals.sum(0)
                    if np.linalg.norm(axis)>1e-5:
                        signed=normals@(axis/np.linalg.norm(axis))
                        folds+=int((signed<-.01).sum())
                for centre, a, b in triangles:
                    rings[tuple(centre)].append(np.cross(a-centre,b-centre))
        scores = {c:sum(np.linalg.norm(n) for n in normals)/(1+.02*np.dot(c,c)) for c,normals in rings.items()}
        owner = max(scores,key=scores.get)
        assert scores[owner]>0 and sum(c==owner for c in rings)==1
        print(model,zone,"contours",len(rings),"original_folded_faces",folds)
