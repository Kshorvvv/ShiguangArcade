// Install a single player in each 4399 game document, including cross-origin game frames.
if((location.protocol==="arcade:" && location.host==="home" && location.pathname==="/local.html") || (location.protocol==="https:" && /(^|\.)(4399\.com|5054399\.com|4399\.net)$/i.test(location.hostname))){
  // Use the browser's own session for this one first-party, CORS-enabled API.
  // Ruffle's normal default stays in force elsewhere, including local files.
  const journeyFrame = location.origin==="https://sda.4399.com" && parent===top && self!==top &&
    document.referrer.startsWith("https://www.4399.com/") &&
    /^\/4399swf\/upload_swf\/ftp15\/csya\/20150127\/1\/v[0-9]+[a-zA-Z0-9_-]*\.html?$/.test(location.pathname);
  const journey = journeyFrame ? (() => {
    let begun=false, progressed=false, failed=false, warned=false;
    const notify = code=>window.webkit.messageHandlers.library.postMessage(code);
    return async (ctx,req,url)=>{
      if(url.origin==="https://save.api.4399.com" && req.method==="POST" && !begun){
        begun=true;
        notify("preparing");
        setTimeout(()=>{if(!progressed && !failed){warned=true;notify("stalled")}},40000);
      }
      if(req.method!=="GET")return;
      if(url.origin===location.origin && begun && /\.(swf|json)$/i.test(url.pathname) && !progressed){
        progressed=true;
        if(warned || failed)notify("resumed");
      }
      // Only constant resource identifiers ever cross the native bridge.
      const manifest=url.origin==="https://stat.api.4399.com" && url.pathname==="/flash_ctrl_version.xml";
      const panel=url.href==="https://cdn.comment.4399pk.com/control/open4399tools_AS3.swf?20230725";
      if(!manifest && !panel)return;
      try {
        const bytes=unpack(await window.webkit.messageHandlers.journey.postMessage(manifest?"manifest":"panel"));
        return mediaReply(bytes,url);
      } catch {
        try {
          const response=await ctx.fetch(req);
          if(!response.ok)throw new Error('Unavailable');
          return response;
        }catch(e){
          if(manifest && !failed && !progressed){failed=true;notify("manifestError")}
          throw e;
        }
      }
    };
  })() : null;
  /*CHANNEL*/
  window.RufflePlayer={config:{socketProxy:gameRoutes,credentialAllowList:journeyFrame ? ["https://save.api.4399.com"] : [],
     publicPath:"arcade://engine/", autoplay:"on", unmuteOverlay:"visible",
     polyfills:true, favorFlash:false, splashScreen:true, logLevel:"error", showSwfDownload:false,
     openUrlMode:"confirm", upgradeToHttps:true}};
  // Non-IE browsers use the <embed> fallback, including its DOM id for ExternalInterface.
  // A converted outer <object> otherwise discards that id. Keep the original embed + SWF.
  (() => {
    const fix = node=>{
      const list = node.matches?.("object>embed") ? [node] : node.querySelectorAll?.("object>embed")||[];
      for(const emb of list) {
        const obj=emb.parentElement;
        if(!emb.id || !emb.src || !obj || obj.tagName!=="OBJECT" || !/shockwave-flash/i.test(emb.type))continue;
        if(!/^clsid:d27cdb6e/i.test(obj.getAttribute("classid")||""))continue;
        const movie=obj.querySelector('param[name="movie" i]')?.value;
        if(movie && new URL(movie,document.baseURI).href!==emb.src)continue;
        obj.replaceWith(emb);
      }
    };
    new MutationObserver(ms=>{for(const m of ms)for(const n of m.addedNodes)if(n.nodeType===1)fix(n)}).observe(document,{subtree:true,childList:true});
  })();
  function mediaReply(bytes,url){
    const mime={swf:"application/x-shockwave-flash",mp3:"audio/mpeg",jpg:"image/jpeg",png:"image/png",xml:"text/xml"}[url.pathname.split('.').pop().toLowerCase()]||"application/octet-stream";
    const reply=new Response(bytes,{headers:{"Content-Type":mime,"Content-Length":String(bytes.length)}});
    Object.defineProperty(reply,"url",{value:url.href});
    return reply;
  }
  async function getFlashAsset(ctx,req){
    const url=new URL(req.url||req,location.href);
    if(journey){const special=await journey(ctx,req,url); if(special)return special;}
    if(location.hostname!=="www.4399.com"||window!==top||(req.method||"GET")!=="GET"||
       url.origin!=="https://sda.4399.com"||!url.pathname.startsWith("/4399swf/upload_swf/"))return ctx.fetch(req);
    try {
      const bytes=unpack(await window.webkit.messageHandlers.media.postMessage(url.href));
      return mediaReply(bytes,url);
    }catch(err){return ctx.fetch(req)}
  }
  function unpack(base){
    let bytes;
    if(Uint8Array.fromBase64)return Uint8Array.fromBase64(base);
    const str=atob(base); bytes=new Uint8Array(str.length);
    for(let i=0;i<bytes.length;i++)bytes[i]=str.charCodeAt(i);
    return bytes;
  }
  async function localRuffleWasm(url){
    const base=await window.webkit.messageHandlers.wasm.postMessage(url.pathname.split('/').pop());
    const bytes=unpack(base);
    return new Response(bytes,{headers:{"Content-Type":"application/wasm","Content-Length":String(bytes.length)}});
  }
  /*ENGINE*/
}
// A slow first visit can finish compiling WebAssembly after the website's own timer.
if(location.protocol==="https:" && location.hostname==="www.4399.com" && window===top && location.pathname.startsWith('/flash/')){
    let shown=false;
    const check=()=>{
      if(!shown && document.querySelector('iframe[src*="/loadimg/blockflashtip"]')){
        shown=true; window.webkit.messageHandlers.library.postMessage("retry");
      }
    };
    new MutationObserver(check).observe(document,{childList:true,subtree:true,attributes:true,attributeFilter:["src"]});check();
}
