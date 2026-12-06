#!/usr/bin/env python3
# Usage: hid_type.py "text"  |  hid_type.py --key ENTER  |  hid_type.py --combo GUI r
import sys, time
DEV = "/dev/hidg0"
m = {}
low = "abcdefghijklmnopqrstuvwxyz"
for i,c in enumerate(low): m[c]=(0,4+i); m[c.upper()]=(0x02,4+i)
digits = {'1':0x1e,'2':0x1f,'3':0x20,'4':0x21,'5':0x22,'6':0x23,'7':0x24,'8':0x25,'9':0x26,'0':0x27}
for d,k in digits.items(): m[d]=(0,k)
for s,d in {'!':'1','@':'2','#':'3','$':'4','%':'5','^':'6','&':'7','*':'8','(':'9',')':'0'}.items(): m[s]=(0x02,digits[d])
sp = {' ':(0,0x2c),'\n':(0,0x28),'\t':(0,0x2b),'-':(0,0x2d),'_':(0x02,0x2d),'=':(0,0x2e),'+':(0x02,0x2e),
      '[':(0,0x2f),'{':(0x02,0x2f),']':(0,0x30),'}':(0x02,0x30),'\\':(0,0x31),'|':(0x02,0x31),
      ';':(0,0x33),':':(0x02,0x33),"'":(0,0x34),'"':(0x02,0x34),'`':(0,0x35),'~':(0x02,0x35),
      ',':(0,0x36),'<':(0x02,0x36),'.':(0,0x37),'>':(0x02,0x37),'/':(0,0x38),'?':(0x02,0x38)}
m.update(sp)
NAMED={'ENTER':0x28,'ESC':0x29,'TAB':0x2b,'SPACE':0x2c,'BACKSPACE':0x2a,'DELETE':0x4c,
       'UP':0x52,'DOWN':0x51,'LEFT':0x50,'RIGHT':0x4f,'HOME':0x4a,'END':0x4d,'F1':0x3a,'F2':0x3b,'F3':0x3c,'F4':0x3d}
MODS={'CTRL':0x01,'SHIFT':0x02,'ALT':0x04,'GUI':0x08}
def send(mod,key):
    with open(DEV,'wb') as f:
        f.write(bytes([mod,0,key,0,0,0,0,0])); f.flush(); f.write(bytes(8)); f.flush()
if sys.argv[1]=='--key': send(0, NAMED[sys.argv[2].upper()])
elif sys.argv[1]=='--combo':
    mod=0; key=0
    for tok in sys.argv[2:]:
        t=tok.upper()
        if t in MODS: mod|=MODS[t]
        elif t in NAMED: key=NAMED[t]
        elif len(tok)==1: key=m[tok][1]
    send(mod,key)
else:
    for ch in sys.argv[1]:
        if ch in m: send(*m[ch]); time.sleep(0.01)
