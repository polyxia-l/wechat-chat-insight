function render(r){
 render.cancel?.()
 if(r.schema_version!=='1.0'||!r.sections?.length||r.sections.some(s=>!Object.hasOwn(names,s.id)))throw Error('不支持的报告格式')
 root.dataset.theme=r.theme
 root.dataset.cover=r.cover
 const start=Date.parse(r.range?.start||r.year+'-01-01'),end=Date.parse(r.range?.end||r.year+'-12-31')
 const period=(iso(start)+' — '+iso(end)).replaceAll('-','.')
 const stamp=r.range?iso(start).slice(0,7)+' – '+iso(end).slice(0,7):r.year
 const leads={
 total:'从第一声问候，到最后一句晚安，群里留下了多少条消息？',
 trend:'把时间拉远一点，看看聊天的起伏。',
 ranking:'每次有人开口，群聊就多了一种声音。',
 calendar:'一个格子，一天的热闹。选中日期，看看那天聊了多少。',
 keywords:'那些反复提起的词，串起了我们聊过的话题。'
 }
 function cover(){
 $('main').innerHTML=`<section id="cover">${$('#art').innerHTML}<div class="intro">
 <div class="group"><svg width="24" height="22" viewBox="0 0 24 22" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="9" cy="7" r="4"/><path d="M2 20a7 7 0 0 1 14 0M16 4a4 4 0 0 1 0 7M17 14q5 1 5 6"/></svg>${safe(r.group)}</div>
 <div class="stamp ${r.range?'range':'normal'}">${safe(stamp)}</div><h1>${safe(r.title)}</h1>
 <div class="sub">${safe(r.subtitle)}</div><time>${period}</time>
 <a class="cta" href="#contents">开始探索　→</a></div></section>
`
 }
 const main=$('main'), sections=r.sections, opened=new Set()
 const title=id=>id==='ranking'?'消息数量排行榜':(r.range?'':'年度')+names[id]
 const reduced=()=>matchMedia('(prefers-reduced-motion: reduce)').matches
 const complete=()=>sections.every(s=>opened.has(s.id))
 let current, pending, busy=false, justFinished=false, last, directoryY=0
 function scenery(){
   const svg=$('#art').content.firstElementChild.cloneNode(true)
   svg.querySelectorAll('.fly,g[transform],path[stroke-dasharray],g[fill="#ffc042"]').forEach(x=>x.remove())
   svg.setAttribute('viewBox','0 345 1440 455')
   svg.setAttribute('class','horizon')
   return svg.outerHTML
 }
 function bubbleTitle(id){
   if(id==='ranking')return '消息数量<br>排行榜'
   if(id==='calendar')return (r.range?'':'年度')+'活跃<br>热力图'
   return (r.range?'':'年度<br>')+names[id]
 }
 function contents(){
   main.innerHTML=`<section id="explore">${scenery()}
    <div class="guide"><small>${safe(r.group)}　·　${safe(stamp)}</small>
    <h2>藏在气泡里的故事</h2><p>轻触气泡，拨开云雾，发现属于我们的记忆。</p></div>
    <div class="sky" data-count="${sections.length}">
    ${sections.map(({id},i)=>`<button class="orb ${opened.has(id)?'known':''}" data-story="${id}" style="--i:${i}" aria-label="${opened.has(id)?title(id):'探索故事 '+(i+1)}">
      <span class="shell"><span class="mark">?</span><b>${bubbleTitle(id)}</b></span>
      <span class="mist left"></span><span class="mist right"></span>
    </button>`).join('')}
    </div>
    <button id="letter" class="${justFinished?'ready':''}" ${complete()?'':'disabled'}>
    <svg width="23" height="18" viewBox="0 0 24 18" fill="none" stroke="currentColor" stroke-width="1.6"><rect x="1" y="1" width="22" height="16" rx="3"/><path d="M2 3L12 11L22 3"/></svg>
    ${complete()?'打开写给我们的信　→':`已探索 ${opened.size} / ${sections.length}　·　探索完即可读信`}</button>
   </section>`
   justFinished=false
   $('#letter').onclick=()=>navigate('end')
   main.querySelectorAll('.orb').forEach(b=>b.onclick=()=>{
     if(busy)return
     const id=b.dataset.story
     last=id
     directoryY=scrollY
     if(opened.has(id))return navigate(id)
     busy=true
     b.classList.add('opening')
     pending=setTimeout(()=>{
       opened.add(id)
       justFinished=complete()
       busy=false
       navigate(id)
     },reduced()?140:1260)
   })
 }
 function story(id){
   const i=sections.findIndex(s=>s.id===id)
   const {data,config}=sections[i]
   main.innerHTML=`<section class="chapter" id="${id}">
    <small>${pad(i+1)}　/　${pad(sections.length)}　　 ${period}</small>
    <h2>${title(id)}</h2><p class="lead">${leads[id]}</p>
    <article></article>
    <footer>${id==='total'?`已排除 ${num(r.notifications)} 条系统通知与 ${num(r.duplicates)} 条重复消息　·　`:''}虚构数据示例</footer>
   </section>`
   const el=$('article')
   if(!data||!Object.keys(data).length||(data.values && !data.values.some(Boolean)))el.innerHTML=empty
   else if(['trend','calendar'].includes(id))plot(el,data,id,start,end)
   else ({total,ranking,keywords})[id](el,data,config)
 }
 function thanks(){
   main.innerHTML=`<section id="thanks">${scenery()}
   <div class="flight" aria-hidden="true"><div></div><div></div><div></div><div></div></div>
   <div class="paper">
   <h2>故事还在继续。</h2>
   <p>感谢你，让这些平凡的日子有了回响。</p>
   <p>那些说过的话、分享过的快乐、偶尔的争论，以及无数个看似普通的瞬间，都已经成为这段共同记忆的一部分。</p>
   <p>愿下一段旅程，我们依然有话可说。</p>
   <strong>EchoTrace · 记录每一段共同的时光</strong>
   </div>
   <div class="exits"><a href="#contents">返回目录</a><button id="again">重新探索</button><a href="#cover">返回报告首页</a></div>
   </section>`
   $('#again').onclick=()=>{last=null;directoryY=0;navigate('contents')}
 }
 function mount(id){
   charts.splice(0).forEach(c=>c.dispose())
   current=id
   const reading=opened.has(id)
   document.body.dataset.view=reading?'story':id
   $('#progress').innerHTML=reading||id==='end'?'<a href="#contents">←　返回探索</a>':id==='contents'?'<a href="#cover">←　报告首页</a>':''
   if(id==='cover')cover()
   else if(id==='contents')contents()
   else if(id==='end')thanks()
   else story(id)
   scrollTo({top:id==='contents'?directoryY:0,behavior:'instant'})
   const focus=id==='contents'&&last?main.querySelector('[data-story="'+last+'"]'):null
   ;(focus||main).focus({preventScroll:true})
   main.classList.remove('away')
   main.firstElementChild.classList.add('enter')
   document.title=(reading?title(id):id==='end'?'写给我们的信':id==='contents'?'气泡探索':r.title)+' · EchoTrace'
   busy=false
 }
 function route(id){
   clearTimeout(pending)
   if(!['cover','contents'].includes(id)&&!opened.has(id)&&!(id==='end'&&complete())){
     id='contents'
     history.replaceState(null,'','#contents')
   }
   busy=true
   main.classList.add('away')
   pending=setTimeout(()=>mount(id),reduced()?60:220)
 }
 function navigate(id){
   if(busy||id===current)return
   if(id==='contents'&&(opened.has(current)||current==='end')&&history.state?.from==='contents'){
     history.back()
     return
   }
   history.pushState({from:current},'','#'+id)
   route(id)
 }
 document.onclick=e=>{
   const a=e.target.closest('a[href^="#"]')
   if(a){e.preventDefault();navigate(a.hash.slice(1))}
 }
 window.onpopstate=()=>route(location.hash.slice(1))
 history.scrollRestoration='manual'
 history.replaceState(null,'','#cover')
 render.cancel=()=>clearTimeout(pending)
 mount('cover')
}
render(sample)



