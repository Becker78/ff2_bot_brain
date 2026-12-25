"""Pass static convex world brushes to the offline SourcePawn tests. No map included."""
import sys,struct,lzma
from pathlib import Path
data=Path(sys.argv[1]).read_bytes()
assert data[:4]==b'VBSP'
def lump(i):
    off,size,version,enc=struct.unpack_from('<4I',data,8+i*16)
    raw=data[off:off+size]
    if raw[:4]==b'LZMA':
        size,packed=struct.unpack_from('<II',raw,4)
        raw=lzma.decompress(raw[12:17]+struct.pack('<Q',size)+raw[17:17+packed],format=lzma.FORMAT_ALONE)
    return raw
def records(fmt,id):
    return list(struct.iter_unpack('<'+fmt,lump(id)))
planes=records('4fi',1)
nodes=records('iii20x',5)
leaves=records('24xHH4x',10)
brushes=records('iii',18)
sides=records('HhhH',19)
indices=[n for n, in records('H',17)]
todo=[struct.unpack_from('<i',lump(14),36)[0]]
ids=set()
for n in todo:
    if n<0:
        first,count=leaves[-1-n]
        ids.update(indices[first:first+count])
    else:
        todo.extend(nodes[n][1:])
out=[]
for i in sorted(ids):
    begin,count,contents=brushes[i]
    if not (contents & 0x1400b): continue
    assert 6<=count<250
    # Old custom BSPs need not order the six axial planes first.
    local=list(sides[begin:begin+count])
    order=[]
    for a in range(3):
        for sign in (-1,1):
            face=next(u for u in local if planes[u[0]][a]==sign and sum(abs(x) for x in planes[u[0]][:3])<1.000001)
            local.remove(face)
            order.append(face)
    order.extend(local)
    out.append(f'{contents} {count}')
    for p,tex,disp,bevel in order:
        out.append(' '.join(map(str,(*planes[p][0:4],bevel))))
print('world solids',len(out)-sum(brushes[i][1] for i in ids if brushes[i][2]&0x1400b))
Path(sys.argv[2]).write_text('\n'.join(out)+'\n')
