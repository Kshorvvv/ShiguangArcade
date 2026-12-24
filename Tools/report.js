(() => {
 if(!/^(.*\.)?(4399\.com|5054399\.com|4399\.net)$/.test(location.hostname)&& location.protocol!=='arcade:')return;
 const log=t=>window.webkit.messageHandlers.test.postMessage([location.hostname+location.pathname.split('/').pop(),Math.round(performance.now()),String(t).substring(0,550)].join(' '));
 ['warn','error','log'].forEach(name=>{const old=console[name]; console[name]=(...t)=>{if(/ruffle|Flash|swf|Error.*(load|wasm|network)|Failed to/.test(t.join(' ')))log(t.join(' ').replace(/https?:[^ "']+/g,url=>{try{let u=new URL(url);return u.hostname+'/**/.'+u.pathname.split('.').pop().slice(-6)}catch{return ''}}));old.apply(console,t)}});
 window.addEventListener('error',e=>log(e.message||e.type));
 for(const t of [900,2600,6800,13000,22000])setTimeout(()=>{
 const p=[...document.querySelectorAll('object,embed,ruffle-player,ruffle-object,ruffle-embed')];
 const frames=[...document.querySelectorAll('iframe')].filter(x=>x.getBoundingClientRect().width>340).map(x=>x.src.split('?')[0].split('/').slice(-1)[0]);
 if (p.length||top===self||/swf|zmh|blockflash/.test(location.href))log(JSON.stringify([document.title.slice(0,24),frames,p.map(e=>[e.id,e.tagName,e.clientWidth,e.clientHeight,e.readyState,!!e.metadata,typeof e.checkflash,e.shadowRoot?.querySelector('#panic')?.textContent?.slice(0,55)]),document.body?.innerText?.includes('不支持')]));
 },t)
})();
