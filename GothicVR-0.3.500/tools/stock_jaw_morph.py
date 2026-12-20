"""Read a stock jaw_open position morph from a Build106 cooked skeletal mesh.

The UMorphTarget exports identify the vertex counts at each LOD. The actual
offsets live in FMorphTargetVertexInfoBuffers in the skeletal mesh export.
Format reference: CUE4Parse, SkeletalMesh/FMorphTargetVertexInfoBuffers.cs.
"""
import struct
import numpy as np

from prepare_npc_parts import load_mesh

U32=struct.Struct("<I")
BATCH=struct.Struct("<IIIiiiIiii")


def _lod_counts(metadata):
    # Skip the short unversioned UObject header. Accept only a table ending
    # on the exact export boundary, including the empty last LOD in Build106.
    for pos in range(min(65,len(metadata)-3)):
        lods=U32.unpack_from(metadata,pos)[0]
        if not 1<=lods<=16:
            continue
        cursor=pos+4
        counts=[]
        for _ in range(lods):
            if cursor+20>len(metadata):
                break
            cooked,vertices,_,sections=struct.unpack_from("<4I",metadata,cursor)
            cursor+=16+sections*4
            if cooked!=1 or cursor+4>len(metadata) or U32.unpack_from(metadata,cursor)[0]>1:
                break
            cursor+=4
            counts.append(vertices)
        if len(counts)==lods and cursor==len(metadata):
            return counts
    return []


def _packed_groups(data,counts):
    n=len(counts)
    pattern=U32.pack(n)
    at=data.find(pattern)
    while at!=-1:
        start=at
        at=data.find(pattern,start+1)
        if start+28+40*n>len(data):
            break
        if any(data[start+k:start+k+4]!=pattern for k in (4+16*n,8+32*n,12+36*n)):
            continue
        first=np.frombuffer(data,"<u4",n,start+12+32*n)
        batches=np.frombuffer(data,"<u4",n,start+16+36*n)
        total,precision,tangent_precision=struct.unpack_from("<Iff",data,start+16+40*n)
        if (total!=sum(map(int,batches)) or not total or first[0]!=0
                or not np.array_equal(first[1:],first[:-1]+batches[:-1])
                or not 0<precision<10 or not 0<tangent_precision<=1):
            continue
        # Packed data starts with one 40-byte record per batch. Verify the
        # enclosing serialized word count before interpreting any data offset.
        marker=U32.pack(total*BATCH.size)
        packed=data.rfind(marker,4,start)
        while packed>=4 and packed+4*U32.unpack_from(data,packed-4)[0]!=start:
            packed=data.rfind(marker,4,packed)
        if packed<4 or packed+total*BATCH.size>start:
            continue
        fields=np.frombuffer(data,"<u4",total*10,packed).reshape(total,10)
        lengths=fields[:,1]>>21
        if np.any(lengths>64):
            continue
        actual=[int(lengths[int(f):int(f)+int(b)].sum()) for f,b in zip(first,batches)]
        if sorted(actual)==sorted(counts):
            yield packed,start,first,batches,actual,precision


def read_jaw_delta(package:bytes, export:bytes, lod:int, vertex_count:int):
    """Return local centimetres per render vertex, or None without a verified match."""
    header=struct.unpack_from("<15I",package)
    names,_=load_mesh(package)
    entries=[]
    for offset in range(header[8],header[9],72):
        begin,size,name,_,outer,kind=struct.unpack_from("<QQIIQQ",package,offset)
        entries.append((names[name],header[1]+begin,size,outer,kind))
    jaw=[item for item in entries if item[0].lower()=="jaw_open"]
    if len(jaw)!=1 or vertex_count<=0 or lod<0:
        return None
    morphs=[e for e in entries if e[3:]==jaw[0][3:]]
    counts=[]
    jaw_count=0
    for entry in morphs:
        _,begin,size,_,_=entry
        per_lod=_lod_counts(package[begin:begin+size])
        if lod>=len(per_lod):
            return None
        counts.append(per_lod[lod])
        if entry==jaw[0]:
            jaw_count=per_lod[lod]
    if jaw_count==0 or counts.count(jaw_count)!=1:
        return None
    for packed,end,first,batches,actual,precision in _packed_groups(export,counts):
        output=np.zeros((vertex_count,3),dtype=np.float32)
        seen=np.zeros(vertex_count,dtype=bool)
        j=actual.index(jaw_count)
        for batch in range(int(first[j]),int(first[j])+int(batches[j])):
            offset,flags,base,x,y,z,tangent,_,_,_=BATCH.unpack_from(export,packed+batch*BATCH.size)
            elements=flags>>21
            widths=[flags>>shift&31 for shift in (0,5,10,15)]
            tangent_width=sum(tangent>>shift&31 for shift in (0,5,10)) if flags&(1<<20) else 0
            stride=sum(widths)+tangent_width
            size=(stride*elements+7)//8
            if packed+offset+size>end:
                return None
            bits=int.from_bytes(export[packed+offset:packed+offset+size],"little")
            masks=[(1<<w)-1 for w in widths]
            for i in range(elements):
                index=base+i+(bits&masks[0])
                if index>=vertex_count or seen[index]:
                    return None
                seen[index]=True
                bits>>=widths[0]
                for axis,minimum in enumerate((x,y,z),1):
                    output[index,axis-1]=((bits&masks[axis])+minimum)*precision
                    bits>>=widths[axis]
                bits>>=tangent_width
        if int(seen.sum())==jaw_count and np.any(output):
            return output
    return None
