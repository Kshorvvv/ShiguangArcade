// Exercise the same adapter with a fake browser bridge and synthetic content only.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const js = readFileSync(new URL('../Sources/channel.js',import.meta.url),'utf8');
const log=[];
let deliver;
const receive=new Promise(resolve=>{deliver=resolve});
const ctx={webkit:{messageHandlers:{gameChannel:{async postMessage(message){
  const {op,bytes}=message;
  if(op==='read')return await receive;
  if(op==='write')log.push([...Buffer.from(bytes,'base64')]);
  return true;
}}}}};
const load=new Function('window','journeyFrame','unpack',js+'\nreturn {gameSocket,gameRoutes};');
const {gameSocket,gameRoutes}=load(ctx,true,s=>Uint8Array.from(Buffer.from(s,'base64')));
assert.equal(load(ctx,false).gameRoutes.length,0);
assert.equal(new Set(gameRoutes.map(r=>r.proxyUrl)).size,gameRoutes.length);
for (const {host,port} of gameRoutes) {
  assert.match(host,/^g[1-8]-zm4[.]4399zmxy[.]com$/);
  assert.ok([3010,3011,3012,3030,3031,3032].includes(port));
}
assert.ok(gameRoutes.some(r=>r.host==='g3-zm4.4399zmxy.com' && r.port===3030));
assert.throws(()=>gameSocket("wss://unexpected.example/"));
const sock=gameSocket(gameRoutes[0].proxyUrl);
const response=new Promise(resolve=>sock.addEventListener('message',e=>resolve([...new Uint8Array(e.data)]),{once:true}));
sock.send(new Blob([new Uint8Array([0,128,255])]));
const ab=new Uint8Array([1,2,3]);sock.send(ab);ab[0]=0;
sock.send('A');
await sock.queue;
assert.equal(sock.bufferedAmount,0);
assert.deepEqual(log,[[0,128,255],[1,2,3],[65]]);
deliver('AwIF');sock.addEventListener('message',()=>{sock.readyState=3},{once:true});
assert.deepEqual(await response,[3,2,5]);
console.log('Synthetic bidirectional messages OK');
