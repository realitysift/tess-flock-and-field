from pathlib import Path
from zipfile import ZipFile
import struct,sys,hashlib

def axml(data):
  u32=lambda p:struct.unpack_from('<I',data,p)[0]
  p=8;strings=[];tags=[]
  def length8(i):
    a=data[i];return (((a&127)<<8)|data[i+1],i+2) if a&128 else (a,i+1)
  def length16(i):
    a=struct.unpack_from('<H',data,i)[0];return (((a&32767)<<16)|struct.unpack_from('<H',data,i+2)[0],i+4) if a&32768 else (a,i+2)
  while p+8<=len(data):
    kind,hdr,size=struct.unpack_from('<HHI',data,p);assert hdr>=8 and size>=hdr and p+size<=len(data)
    if kind==1:
      count,styles,flags,start,sty=struct.unpack_from('<5I',data,p+8)
      for i in range(count):
        q=p+start+u32(p+hdr+4*i)
        if flags&256:
          _,q=length8(q);n,q=length8(q);strings.append(data[q:q+n].decode('utf-8'))
        else:
          n,q=length16(q);strings.append(data[q:q+2*n].decode('utf-16le'))
    elif kind==0x102:
      ext=p+hdr;ns,n,astart,asz,count,_,_,_=struct.unpack_from('<II6H',data,ext)
      tag=strings[n];attrs={}
      for i in range(count):
        a=ext+astart+i*asz;ns,n,raw,_,_,typ,v=struct.unpack_from('<IIIHBBI',data,a)
        attrs[strings[n]]=strings[raw] if raw!=0xffffffff else strings[v] if typ==3 else v
      tags.append((tag,attrs))
    p+=size
  return tags

def sparse(z):
  raw=z.read('assets/assets.sparsepck');assert struct.unpack_from('<4sIIIIIQQ',raw)==(b'GDPC',4,4,8,0,6,0,104)
  count,=struct.unpack_from('<I',raw,104);p=108;paths=set()
  for i in range(count):
    n,=struct.unpack_from('<I',raw,p); assert n>0 and n%4==0
    name=raw[p+4:p+4+n].rstrip(b'\0').decode();assert name not in paths and '..' not in name and not name.startswith('/')
    p+=n+4;offset,size,md,flags=struct.unpack_from('<QQ16sI',raw,p);p+=36
    data=z.read('assets/'+name);assert offset==0 and flags==0 and len(data)==size and hashlib.md5(data).digest()==md,name;paths.add(name)
  assert p==len(raw) and paths|{'assets.sparsepck','_cl_'}=={n[7:] for n in z.namelist() if n.startswith('assets/')}
  return count

with ZipFile(sys.argv[1]) as z:
  tags=axml(z.read('AndroidManifest.xml'));md=next(a for t,a in tags if t=='manifest'); print('MANIFEST',md)
  perms=[a.get('name') for t,a in tags if t.startswith('uses-permission')];print('PERMISSIONS',perms)
  assert md['package']=='uk.ajlabs.tess.daytest' and int(md['versionCode'])==int(sys.argv[2]) and md['versionName']==f'0.{sys.argv[2]}-dev'
  assert 'android.permission.INTERNET' not in perms
  print('SPARSE indexed and byte/MD5 matched',sparse(z))
