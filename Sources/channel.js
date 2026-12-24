// Map the configured Ruffle sockets to the app, not to a web proxy. Keep this
// helper local to the Ruffle loader. The page's WebSocket stays untouched.
const gameRoutes = [];
if(journeyFrame){
  for(let n=1;n<=8;n++)for(const port of [3010,3011,3012,3030,3031,3032]) {
    const host="g"+n+"-zm4.4399zmxy.com";
    gameRoutes.push({host,port,proxyUrl:"wss://journey.invalid/four/"+n+"/"+port});
  }
}
function gameSocket(url){
  const route=gameRoutes.find(x=>x.proxyUrl===url);
  if(!route)throw new Error("Unsupported game channel");
  return new JourneyConnection(route);
}
class JourneyConnection extends EventTarget {
  constructor(gameRoute){
    super();
    this.id=crypto.randomUUID();
    this.url=gameRoute.proxyUrl;
    this.binaryType="arraybuffer";
    this.bufferedAmount=0;
    this.readyState=0;
    this.opened=this.call("open",{host:gameRoute.host,port:String(gameRoute.port)});
    this.queue=this.opened;
    this.consume();
  }
  call(op,params={}){
    return window.webkit.messageHandlers.gameChannel.postMessage({op,id:this.id,...params});
  }
  async consume(){
    try {
      await this.opened;
      if(this.readyState!==0)return;
      this.readyState=1;
      this.dispatchEvent(new Event("open"));
      while(this.readyState===1){
        const bytes=unpack(await this.call("read"));
        if(this.readyState!==1)return;
        this.dispatchEvent(new MessageEvent("message",{data:bytes.buffer}));
      }
    } catch {this.finish(false)}
  }
  send(value){
    if(this.readyState>=2)throw new Error("Connection closed");
    // gloo-net 0.7 sends immutable Blobs. Also accept strings and snapshot any
    // typed array before WASM can reuse it. Preserve ordering across async reads.
    const packet=value instanceof Blob?value:new Blob([value]);
    const size=packet.size;
    if(!size)return;
    if(size>1048576 || this.bufferedAmount+size>4194304){this.finish(false);return}
    this.bufferedAmount+=size;
    this.queue=this.queue.then(async()=>{
      if(this.readyState>=2)return;
      const data=new Uint8Array(await packet.arrayBuffer());
      if(this.readyState>=2)return;
      let bytes;
      if(data.toBase64)bytes=data.toBase64();
      else {
        let raw="";
        for(let i=0;i<size;i+=8192)raw+=String.fromCharCode(...data.subarray(i,i+8192));
        bytes=btoa(raw);
      }
      await this.call("write",{bytes});
      this.bufferedAmount-=size;
    }).catch(()=>this.finish(false));
  }
  close(){this.finish(true)}
  finish(clean){
    if(this.readyState>=2)return;
    this.readyState=3;
    void this.call("close").catch(()=>{});
    if(!clean)this.dispatchEvent(new Event("error"));
    this.dispatchEvent(new CloseEvent("close",{code:clean?1000:1006,wasClean:clean}));
  }
}
