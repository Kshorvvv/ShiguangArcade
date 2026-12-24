(async()=>{
 const status=document.querySelector("p");
 try {
  const r=window.RufflePlayer.newest();
  const player=r.createPlayer();
  document.body.appendChild(player);
  const resp=await fetch("arcade://home/opened.swf");
  if(!resp.ok)throw new Error("读取失败");
  const data=new Uint8Array(await resp.arrayBuffer());
  await player.ruffle().load({data,autoplay:"on",allowScriptAccess:false,openUrlMode:"deny",allowNetworking:"none",letterbox:"on",showSwfDownload:false});
  status.remove();player.focus()
 } catch(e){status.textContent="未能播放这个 SWF。请检查它是否需要其他资源，或按 ⌘O 换一个。";console.error('SWF Error',String(e))}
})();
