"""Repackage the official Ruffle 0.7.0 self-hosted loader just for the ZM4 frame.
Its AMF implementation predates the 0.8 regression with object references.
No game code or API response is changed.
"""
import hashlib, io, tarfile, sys, json
from pathlib import Path
dest = Path(sys.argv[1])
archive = Path('Vendor/ruffle-rs-ruffle-0.7.0.tgz').read_bytes()
if hashlib.sha256(archive).hexdigest() != '612791b6cf942869f738be00b8d22e709dbc8d0e415b31e08341cff441101c9a':
    raise ValueError('Unexpected 0.7.0 archive')
def patch(s, old, new, times=1):
    if s.count(old) != times: raise ValueError(old)
    return s.replace(old, new)
with tarfile.open(fileobj=io.BytesIO(archive)) as arc:
    def data(name): return arc.extractfile('package/'+name).read()
    if json.loads(data('package.json'))['version']!='0.7.0': raise ValueError('Bad version')
    def script(name): return data(name).decode().split('//# sourceMappingURL=')[0]
    engine = '\n'.join(script('core.ruffle.'+h+'.js') for h in ['6638d5984d6cba8d1348','26de3312b539487eb4fd']) + '\n' + script('ruffle.js')
    engine = patch(engine,'new WebSocket(Me(e,_))','gameSocket(Me(e,_))',2)
    engine = patch(engine,'return e.fetch(_)','return getFlashAsset(e,_)')
    engine = patch(engine,'return he(We(e).fetch(We(_)))','return he(getFlashAsset(We(e),We(_)))')
    engine = patch(engine,'l=await fetch(s),u=', 'l=await localRuffleWasm(s),u=')
    engine = engine.replace('self.webpackChunkruffle_selfhosted','localChunks')
    for i,h in enumerate(['c7d4ced1d26c26f2ec27','ff12cd6816cfce0d1ce8']):
        name = h+'.wasm'
        payload = data(name)
        if not payload.startswith(b'\0asm'): raise ValueError('Invalid module')
        new='ruffle_web_zm4.V7'+str(i)+'.wasm'
        engine=patch(engine,name,new)
        (dest/new).write_bytes(payload)
    for license in ['LICENSE_APACHE','LICENSE_MIT']:
        (dest/(license+'_v7')).write_bytes(data(license))
    (dest/'journey.js').write_text('let localChunks;\n'+engine+'\n')
