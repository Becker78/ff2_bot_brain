"""Check invalid header, truncation, bad count, bad geometry and missing neighbor."""
import os,struct,subprocess,tempfile
def vertex(id_,x,arc):
    return (struct.pack('<ii8f',id_,0,x,-10.,0.,x+20.,10.,0.,0.,0.)
           +struct.pack('<I',len(arc))+b''.join(struct.pack('<I',a) for a in arc)
           +bytes(12+1+4+2+8+24+4+4+4))
head=struct.pack('<4IBHBI',0xfeedface,16,2,150000,1,0,1,2)
good=head+vertex(101,0.,[102])+vertex(102,70.,[])
bad=[b'',good[:14],good[:-1],b'x'+good[1:],good[:4]+struct.pack('<I',17)+good[8:],head[:-4]+struct.pack('<I',0xfffffff0),head+vertex(101,0.,[103])+vertex(102,70.,[]),head+vertex(101,float('nan'),[102])+vertex(102,70.,[]),head+vertex(101,0.,[102])+vertex(101,70.,[])]
with tempfile.NamedTemporaryFile() as f:
    for n,b in enumerate([good]+bad):
        f.seek(0);f.write(b);f.truncate();f.flush()
        res=subprocess.run(['./spshell','nav.smx'],env={**os.environ,'NAV_TEST_FILE':f.name},capture_output=True)
        if n==0:assert res.returncode==0 and b'nodes=2' in res.stdout and b'edges=1' in res.stdout
        else:assert b'REJECT' in res.stdout,(n,res.stdout,res.stderr)
print('NAV fixtures: accepted 1 valid, rejected',len(bad),'invalid')
