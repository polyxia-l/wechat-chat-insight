const $=s=>document.querySelector(s), root=document.documentElement
const sample=JSON.parse($('#report').textContent)
const safe=x=>String(x??'').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
const num=x=>x==null?'—':x.toLocaleString('zh-CN',{maximumFractionDigits:2})
const pad=n=>String(n).padStart(2,'0')
const names={total:'消息总量',trend:'活跃趋势',ranking:'成员排行',calendar:'活跃热力图',keywords:'关键词'}
const units={month:'月',week:'周',day:'日',hour:'小时',weekday:'星期'}
const week='一二三四五六日',day=86400000
const iso=t=>new Date(t).toISOString().slice(0,10)
const monday=t=>(new Date(t).getUTCDay()+6)%7
const charts=[]
const css=k=>getComputedStyle(root).getPropertyValue('--'+k).trim()
const empty='<p>这段时间暂无可展示的数据</p>'
function total(el,d,c){
 const types={1:'文字',3:'图片',34:'语音',43:'视频',47:'表情',49:'分享'}
 el.innerHTML=`<div class="summary"><div><strong>${num(d.count)}</strong> 条消息
 <div class="metrics">${[['日均消息',d.daily],['月均消息',d.monthly],['活跃天数',d.active]].map(([k,v])=>`<div>${k}<b>${num(v)}</b></div>`).join('')}</div></div>
 ${c.show_types&&d.types?`<div class="types">${Object.entries(d.types).map(([k,v])=>`<div class="bar"><span>${types[k]||'类型 '+safe(k)}</span><i style="--w:${100*v/(Math.max(...Object.values(d.types))||1)}%"></i><b>${num(v)}</b></div>`).join('')}</div>`:''}</div>`
}
function ranking(el,d){
 if(!d.items?.length&&!d.unknown&&!d.others)return el.innerHTML=empty
 const rows=d.items.map(({name,count,share},i)=>`<div class="rank ${i<3?'leader':''} ${i===0?'first':''}"><em>${pad(i+1)}</em><b>${safe(name||'匿名成员')}</b><i style="--w:${100*count/(d.items[0].count||1)}%"></i><b>${num(count)} 条</b><span>${num(share*100)}%</span></div>`)
 el.innerHTML=`<p>TOP ${num(d.top)} · 按消息量排序，占比以全部消息为基数</p>${rows.slice(0,5).join('')}${rows.length>5?`<details><summary>完整榜单 · ${rows.length} 人</summary>${rows.slice(5).join('')}</details>`:''}<p>其他成员${d.other_members!=null?'（'+num(d.other_members)+' 人）':''}发出 ${num(d.others)} 条　·　身份未识别 ${num(d.unknown)} 条</p>`
}
function keywords(el,d){
 if(!d.items?.length)return el.innerHTML=empty
 el.innerHTML=`<div class="cloud">${d.items.map(({word,weight},i)=>`<button style="--size:${+weight};order:${i%2?i:-i}">${safe(word)}</button>`).join('')}</div>
 <output></output><details><summary>全部关键词 · ${d.items.length} 个</summary>
 ${d.items.map(({word,count,weight},i)=>`<div class="word"><span>${pad(i+1)}　${safe(word)}</span><b>${num(count)} 次</b>权重 ${num(weight)}</div>`).join('')}</details>`
 const show=x=>el.querySelector('output').textContent=`${x.word}　${num(x.count)} 次　·　权重 ${num(x.weight)}`
 el.querySelectorAll('button').forEach((b,i)=>b.onclick=b.onfocus=b.onmouseenter=()=>show(d.items[i]))
 show(d.items[0])
}
function heat(box,values,start){
 const offset=monday(start)
 box.innerHTML=`<div class="scroll"><div class="grid" style="--cols:${Math.ceil((offset+values.length)/7)}">${[...week].map((v,i)=>`<small style="grid-area:${i+2}/1">${v}</small>`).join('')}</div></div><div class="legend"><span class="hint">左右滑动</span>0 <u></u> 少 <u></u><u></u><u></u><u></u> 多</div><output></output>`
 const grid=box.querySelector('.grid'),max=Math.max(...values)||1
 values.forEach((v,i)=>{
 const date=iso(start+day*i),col=2+Math.floor((offset+i)/7)
 if(i===0||date.endsWith('-01')){
 const label=document.createElement('small')
 label.textContent=date.slice(5,7)+'月'
 label.style.gridArea='1/'+col
 grid.append(label)
 }
 const cell=document.createElement('button')
 cell.style.gridArea=(2+(i+offset)%7)+'/'+col
 cell.style.background=v==null?'transparent':`var(--h${Math.ceil(v/max*4)})`
 cell.setAttribute('aria-label',date+' · '+num(v)+' 条')
 cell.onclick=cell.onmouseenter=cell.onfocus=()=>box.querySelector('output').textContent=cell.getAttribute('aria-label')
 grid.append(cell)
 if(!i)cell.onclick()
 })
}
function plot(el,d,id,start,end){
 const calendar=id==='calendar'
 const sets={[d.unit]:d.values,...d.series}
 el.innerHTML='<div class="tabs"></div><div class="plot"></div>'
 const box=el.lastChild
 let chart
 function draw(u,b){
 if(chart){charts.splice(charts.indexOf(chart),1);chart.dispose();chart=null}
 el.querySelectorAll('button[data-unit]').forEach(x=>x.setAttribute('aria-pressed',x===b))
 box.replaceChildren()
 const vs=sets[u]
 if(!vs?.length)return box.innerHTML=empty
 if(calendar&&u==='day'){
 heat(box,vs,start)
 const scroll=box.firstChild
 box.querySelector('.hint').hidden=scroll.scrollWidth<=scroll.clientWidth
 return
 }
 const dates=vs.map((_,i)=>{
 if(u==='hour')return pad(i)+':00'
 if(u==='weekday')return '周'+week[i]
 if(u==='month'){const t=new Date(start);return iso(t.setUTCMonth(t.getUTCMonth()+i,1)).slice(0,7)}
 if(u==='day')return iso(start+i*day)
 const t=start+(i*7-monday(start))*day
 return iso(Math.max(t,start))+' 至 '+iso(Math.min(t+6*day,end))
 })
 box.innerHTML='<div class="chart"></div><details><summary>查看明细</summary></details>'
 dates.forEach((s,i)=>{const line=document.createElement('p');line.textContent=s+'　'+num(vs[i])+' 条';box.lastChild.append(line)})
 chart=echarts.init(box.firstChild,null,{renderer:'svg'})
 charts.push(chart)
 const color=css('primary'),long=vs.length>40
 chart.setOption({animationDuration:matchMedia("(prefers-reduced-motion: reduce)").matches?0:350,grid:{left:5,right:20,top:32,bottom:long?60:12,containLabel:true},
 tooltip:{trigger:'axis',confine:true,renderMode:'richText',triggerOn:'mousemove|click',backgroundColor:css('card'),textStyle:{color:css('ink')}},
 dataZoom:long?[{type:'slider',height:20,bottom:6,showDetail:false,borderColor:css('line'),fillerColor:css('h1')}]:[],
 xAxis:{type:'category',data:dates,axisTick:{show:false},axisLine:{show:false},axisLabel:{color:css('muted'),hideOverlap:true,formatter:v=>u==='month'?(iso(start).slice(0,4)!==iso(end).slice(0,4)?v.slice(2).replace('-','年'):v.slice(5))+'月':['day','week'].includes(u)?v.slice(5,10):v}},
 yAxis:{type:'value',minInterval:1,axisLabel:{color:css('muted')},splitLine:{lineStyle:{color:css('line'),type:'dashed'}}},
 series:[{name:'消息数',type:calendar?'bar':'line',data:vs,barMaxWidth:46,symbol:'circle',symbolSize:9,showSymbol:vs.length<=24,lineStyle:{width:3},itemStyle:{color,borderRadius:[6,6,0,0]},areaStyle:calendar?undefined:{color:new echarts.graphic.LinearGradient(0,0,0,1,[{offset:0,color:css('h2')},{offset:1,color:css('card')}])}}]})
 }
 for(const [u,label] of Object.entries(units))if(sets[u]){
 const b=document.createElement('button');b.dataset.unit=u;b.textContent=label;b.onclick=()=>draw(u,b);el.firstChild.append(b)
 }
 (el.querySelector('[data-unit='+d.unit+']')||el.firstChild.firstChild)?.click()
}
window.addEventListener('resize',()=>{
 charts.forEach(c=>c.resize())
 const sc=$('.scroll')
 if(sc)$('.hint').hidden=sc.scrollWidth<=sc.clientWidth
})
const menu=$('#menu')
let observer
function render(r){
 if(r.schema_version!=='1.0'||!r.sections?.length||r.sections.some(s=>!Object.hasOwn(names,s.id)))throw Error('不支持的报告格式')
 charts.splice(0).forEach(c=>c.dispose())
 observer?.disconnect()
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
 const links=r.sections.map(({id},i)=>`<a href="#${id}">${pad(i+1)}　${names[id]}</a>`).join('')
 $('nav').innerHTML='<a href="#cover">封面</a>'+links+'<a href="#end">尾声</a>'
 $('main').innerHTML=`<section id="cover">${$('#art').innerHTML}<div class="intro">
 <div class="group"><svg width="24" height="22" viewBox="0 0 24 22" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="9" cy="7" r="4"/><path d="M2 20a7 7 0 0 1 14 0M16 4a4 4 0 0 1 0 7M17 14q5 1 5 6"/></svg>${safe(r.group)}</div>
 <div class="stamp ${r.range?'range':'normal'}">${safe(stamp)}</div><h1>${safe(r.title)}</h1>
 <div class="sub">${safe(r.subtitle)}</div><time>${period}</time>
 <a class="cta" href="#contents">开始阅读　↓</a></div></section>
 <section id="contents"><h2>报告目录</h2><div>${links}</div></section>
 ${r.sections.map(({id},i)=>`<section id="${id}" class="chapter"><small>CHAPTER　${pad(i+1)}　 /　 ${period}</small><h2>${r.range?'':'年度'}${names[id]}</h2><p class="lead">${leads[id]}</p><article></article></section>`).join('')}
 <section id="end"><div class="stamp">✦</div><h2>故事还在继续。</h2><time>${period}</time><p>已排除 ${num(r.notifications)} 条系统通知与 ${num(r.duplicates)} 条重复消息</p><p>EchoTrace · 虚构数据示例</p><a class="cta" href="#cover">回到顶部　↑</a></section>`
 r.sections.forEach(({id,data,config})=>{
 const el=$('#'+id+' article')
 if(!data||!Object.keys(data).length)el.innerHTML=empty
 else if(['trend','calendar'].includes(id))plot(el,data,id,start,end)
 else ({total,ranking,keywords})[id](el,data,config)
 })
 observer=new IntersectionObserver(entries=>entries.forEach(e=>{if(e.isIntersecting){e.target.classList.add('arrive');observer.unobserve(e.target)}}))
 document.querySelectorAll('.chapter').forEach(el=>observer.observe(el))
 track()
}
function track(){
 const current=[...document.querySelectorAll('section')].filter(x=>x.getBoundingClientRect().top<innerHeight*.48).pop()
 document.querySelectorAll('nav a').forEach(a=>a.classList.toggle('active',a.hash==='#'+current?.id))
 $('#progress').textContent=current?.querySelector('h2')?.textContent||''
 $('header').classList.toggle('reading',scrollY>50)
}
addEventListener('scroll',track,{passive:true})
document.addEventListener('click',e=>{if(!e.target.closest('#menu summary'))menu.open=false})
render(sample)




