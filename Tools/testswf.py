# Original 3-frame colour test. Has no ActionScript, sound, or network calls.
import struct, pathlib
def short(n):return struct.pack('<H',n)
bits='01111'+''.join(format(i,'015b') for i in (0,12800,0,8000))
rect=int(bits.ljust((len(bits)+7)//8*8,'0'),2).to_bytes((len(bits)+7)//8,'big')
s=rect+short(1<<8)+short(3)
for rgb in ((100,175,214),(254,177,95),(106,211,169)):
 s+=short(9*64+3)+bytes(rgb)+short(64)
s+=short(0)
pathlib.Path('Build/Test.swf').write_bytes(b'FWS'+bytes([8])+struct.pack('<I',len(s)+8)+s)
