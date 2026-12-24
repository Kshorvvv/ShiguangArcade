const el=id=>document.getElementById(id), names=['七魔王篇','十殿阎罗篇','大闹天庭篇','洪荒大劫篇','上古天帝篇'];
let version=4,stars=[],isFav=false;
function choose(n){
 version=n;el('number').textContent='一二三四五'[n-1];el('num').textContent=n;el('chapter').textContent=names[n-1];
 Array.from(el('switch').children).forEach((x,i)=>{x.classList.toggle('on',n===i+1);x.setAttribute('aria-pressed',n===i+1)});
}
names.forEach((name,i)=>{const b=document.createElement('button');b.textContent=i+1;b.title='造梦西游 '+(i+1)+' · '+name;b.setAttribute('aria-label',b.title);b.onclick=()=>choose(i+1);el('switch').append(b)});choose(4);
el('start').onclick=()=>{location.href='https://www.4399.com/flash/zmhj.htm?g='+version};
el('keys').onclick=()=>{location.href='arcade://home/keys.html'};
el('file').onclick=()=>window.webkit.messageHandlers.library.postMessage("open");
const cards=[
 ['拳王 Wing 1.91','双人对战　/　Flash','118482_4.htm'],
 ['死神 VS 火影 3.3','双人对战　/　Flash','205551_4.htm'],
 ['黄金矿工双人版','双人协作　/　H5','232532_3.htm']];
const icons=['<path d="M32 7 12 28h12l-4 17 20-24H29Z"/>','<path d="m10 10 7 2 22 22-4 4-22-22zm31 0-7 2-21 22 4 4 21-22z"/><path d="m9 30 13 13M30 43l13-13M16 36l-7 7m27-7 7 7" stroke="currentColor" stroke-width="3"/>','<path d="m8 22 9-10h18l9 10-18 19z"/><path d="M8 22h36M19 22l7-10 7 10-7 18z" stroke="#5e4232" stroke-width="2" fill="none"/>','<path d="m26 8 5 11 13 2-9.5 9 2.5 13-11-6.5L15 43l2.5-13L8 21l13-2z"/>'];
function render(){
 el('count').textContent=stars.length;el('games').replaceChildren();el('pick').classList.toggle('selected',!isFav);el('fav').classList.toggle('selected',isFav);
 const show=isFav?stars.map(x=>[x.name,'打开收藏',x.url]):cards;
 if(!show.length){const a=document.createElement('div');a.className="empty";a.textContent="打开喜欢的游戏，点地址栏旁的 ☆ 把它留在这里。";el('games').append(a)}
 show.forEach(([name,label,url],i)=>{
  let k=isFav?3:i,color=['#ff907a','#adadff','#ffcb72','#8fdbc1'][k];
  let a=document.createElement('a');a.className='card';a.href=isFav?url:'https://www.4399.com/flash/'+url;a.title=name;
  a.innerHTML='<svg viewBox="0 0 52 52" style="" fill="currentColor" color="'+color+'"><rect width="52" height="52" rx="14" opacity=".13"/>'+icons[k]+'</svg><div><strong></strong><small></small></div><span class="arrow">›</span>';
  a.querySelector('strong').textContent=name;a.querySelector('small').textContent=label;el('games').append(a);
 })
}
el('pick').onclick=()=>{isFav=false;render()};el('fav').onclick=()=>{isFav=true;render()};
window.libraryData=list=>{stars=list;render()};render();
