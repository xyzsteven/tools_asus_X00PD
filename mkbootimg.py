#!/usr/bin/env python3
"""Repack a boot image (Magisk ramdisk) with the 4.9 kernel and an overlay.d script: mkbootimg.py stock-boot.img kernel k49.rc output.img"""
import sys,struct,hashlib
d=open(sys.argv[1],'rb').read();ks,ka,rs,ra,ss,sa,ta,pg,ver,osv=struct.unpack('<10I',d[8:48]);al=lambda n:(n+pg-1)//pg*pg
assert d[:8]==b'ANDROID!' and ss==0 and ver==0
r=d[pg+al(ks):pg+al(ks)+rs];assert r[:6]==b'070701';k=open(sys.argv[2],'rb').read()
def ent(n,m,c,i):
    n=n.encode()+b'\0';h=b'070701'+b''.join(b'%08X'%v for v in(i,m,0,0,1,0,len(c),0,0,0,0,len(n),0))+n
    return h+bytes(-len(h)%4)+c+bytes(-len(c)%4)
r+=bytes(-len(r)%4)+ent('overlay.d/k49.rc',0o100644,open(sys.argv[3],'rb').read(),900001)+ent('TRAILER!!!',0,b'',0)
h=hashlib.sha1()
for x in(k,r,b''):h.update(x+struct.pack('<I',len(x)))
hd=d[:8]+struct.pack('<I',len(k))+d[12:16]+struct.pack('<I',len(r))+d[20:576]+h.digest().ljust(32,b'\0')+d[608:pg]
pad=lambda x:x+bytes(al(len(x))-len(x));open(sys.argv[4],'wb').write(pad(hd)+pad(k)+pad(r));print('ok',len(k),len(r))
