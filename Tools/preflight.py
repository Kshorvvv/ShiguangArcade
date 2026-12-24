from pathlib import Path
from xml.etree import ElementTree
import json, sys
base = Path(sys.argv[1])
assert json.loads((base/"package.json").read_text())["version"]=="0.8.0"
js=(base/"ruffle.js").read_text()
for marker in ['new WebSocket(E(A,e))','new WebSocket(B(A,e))','Yj.installRuffle("local");','let d=await fetch(c);','return A.fetch(e)','let j=a(A).fetch(a(e))','var X6=null;async function Ca(t){X6===null&&(X6=Wd(t))']:
    assert js.count(marker)==1, 'Unexpected Ruffle build: '+marker
assert len(list(base.glob('*.wasm')))==2
for name in base.glob('*.wasm'):
    assert name.name in js and name.read_bytes()[:4]==b'\x00asm'
assert (Path('Sources')/'engine.js').read_text().count('/*ENGINE*/')==1
assert (Path('Sources')/'engine.js').read_text().count('/*CHANNEL*/')==1
ElementTree.parse('Home/scene.svg')
print('Ruffle 0.8.0, both modules and artwork verified.')
