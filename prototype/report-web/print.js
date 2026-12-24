async function printReport(only, paper) {
 const r=sample
 const start=Date.parse(r.range?.start||r.year+'-01-01'),end=Date.parse(r.range?.end||r.year+'-12-31')
 const period=iso(start)+'  —  '+iso(end)
 root.dataset.theme='starry'
 root.dataset.cover=r.cover
 document.body.dataset.view='static'
 const main=$('main')
 main.replaceChildren()
 const emblem=$('.brand img').cloneNode()
 emblem.style.cssText='width:1.6em;height:1.35em;vertical-align:middle;margin-right:.35em;object-fit:contain'
 const signature=emblem.outerHTML+'忆尘 Dustoria'
 $('header').remove()
 const style=document.createElement('style')
 style.textContent=`
 @page{size:210mm 297mm;margin:0}
 *{animation:none!important;transition:none!important;print-color-adjust:exact}
 body{font:16px/1.6 "Segoe UI","Microsoft YaHei","SimHei",sans-serif}
 .folio{position:relative;background:linear-gradient(#0b1329b8,#10192df0 33%,#10192df5 87%,#10192dc9),var(--night) center bottom/100% 100% no-repeat,var(--bg);width:794px;padding:48px 48px 70px;break-inside:avoid;break-after:page;isolation:isolate}
 .folio:last-child{break-after:auto}
 .paperPrint .folio{height:1122px}
 .folio:before{content:'';position:absolute;inset:0 0 auto;height:2px;background:linear-gradient(90deg,transparent,var(--gold),transparent)}
 .folio h2{font-size:36px;margin:22px 0 8px}
 .folio h3{margin:12px 0 18px;font-size:17px;color:var(--primary)}
 .folio small{color:var(--muted)}
 .folio footer{position:absolute;bottom:24px;left:48px;right:48px;border-top:1px solid var(--line);padding-top:9px;color:var(--muted);font-size:13px;display:flex;justify-content:space-between}
 .folio article{box-shadow:inset 0 0 0 1px var(--edge);border-radius:20px;padding:18px 22px}
 .folio .chart{height:312px}
 .folio .rank,.folio .word,.folio .bar{padding:9px 0;border-bottom:1px solid var(--line)}
 .folio .rank b:first-of-type{width:34%}
 .folio .summary{display:block}
 .folio .metrics{justify-content:flex-start;gap:50px;margin-bottom:22px}
 .folio .metrics b{font-size:26px}
 .folio .cloud{padding:12px 0}
 .folio .cloud button{font-size:calc(14px + var(--size)*32px)}
 .folio .grid{grid-template-columns:20px repeat(var(--cols),minmax(0,1fr));gap:3px}
 .folio .grid button{max-width:22px}
 .folio .scroll{overflow:visible;padding-right:20px}
 .folio .legend .hint,.folio output,.folio .tabs,.folio summary{display:none}
 .folio .figures{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px;font-size:14px;font-variant-numeric:tabular-nums;border-bottom:1px solid var(--line);padding:8px 0}
 .folio .figures span{display:flex;justify-content:space-between;gap:6px}
 .folio .figures b{color:var(--primary)}
 .folio .weeks{grid-template-columns:repeat(2,minmax(0,1fr))}
 .front{min-height:1122px;padding:64px 60px 510px;background:linear-gradient(#0b132940,#10192d88 54%,transparent 85%),var(--night) center bottom/100% 100% no-repeat,var(--bg)}
 .front .scene{top:auto;height:442px;width:100%;left:0}
 .front h1{font-size:48px;line-height:1.24;margin:15px 0}
 .front strong{font:76px/1.15 Georgia,serif}
 .front .kicker{font-size:23px;font-weight:700;margin-bottom:60px;color:var(--primary)}
 .front p{font-size:20px}
 [data-cover=centered] .front{text-align:center}
 [data-cover=stripe] .front h1{padding-left:20px;border-left:9px solid var(--primary)}
 `
 document.head.append(style)
 main.className=paper?'paperPrint':''
 const backdrop=new Image()
 backdrop.src=css('night').slice(5,-2)
 await backdrop.decode().catch(()=>{})
 await document.fonts.ready
 const probe=document.createElement('canvas').getContext('2d')
 probe.font='28px "Microsoft YaHei",SimHei,sans-serif'
 const glyph=c=>{probe.clearRect(0,0,48,48);probe.fillText(c,2,32);return probe.canvas.toDataURL()}
 if(glyph('年')===glyph('群'))throw Error('缺少中文字体，请安装简体中文字体后重试')
 const pages=[]
 function sheet(cls=''){
   const el=document.createElement('div')
   el.className='folio '+cls
   pages.push(el)
   main.append(el)
   return el
 }
 if(!only){
   const front=sheet('front')
   front.innerHTML=`${$('#art').innerHTML}<div class="kicker">${signature}</div><h3>${safe(r.group)}</h3><strong>${safe(r.year||'时光回廊')}</strong><h1>${safe(r.title)}</h1><p>${safe(r.subtitle)}</p><small>${period}</small>`
   for(let size=48;front.querySelector('small').getBoundingClientRect().bottom>655&&size>=18;size-=2){
     front.querySelector('h1').style.fontSize=size+'px'
     front.querySelector('p').style.fontSize=Math.max(14,size/2)+'px'
     front.querySelector('h3').style.fontSize='15px'
     front.querySelector('.kicker').style.marginBottom='14px'
   }
   if(front.querySelector('small').getBoundingClientRect().bottom>665)throw Error('封面文字过长，请缩短标题或副标题')
 }
 for(const [index,{id,data:d,config:c}] of r.sections.entries()){
   if(only&&id!==only)continue
   let page,box,part=0
   function next(){
     page=sheet()
     page.dataset.module=id
     page.innerHTML=`<small>${signature}　 /　 ${period}</small><h2>${id==='ranking'?'消息数量排行榜':(r.range?'':'年度')+names[id]}${part++?' · 续':''}</h2><h3>${safe(r.group)}　 /　 ${safe(r.title)}${d.unit?'　·　按'+units[d.unit]:''}</h3><article></article>`
     box=page.lastChild
   }
   function add(node){
     box.append(node)
     if(box.offsetTop+box.offsetHeight>1048){
       node.remove()
       if(!box.childElementCount)throw Error('内容过长，无法完整分页')
       next()
       box.append(node)
       if(box.offsetTop+box.offsetHeight>1048)throw Error('单行过长，请缩短报告标题')
     }
   }
   function textLine(value){
     const line=document.createElement('p')
     line.textContent=value
     add(line)
   }
   next()
   const tmp=document.createElement('div')
   if(!Object.keys(d).length){box.innerHTML=empty;continue}
   if(id==='total'){
     total(tmp,d,c)
     const bars=[...tmp.querySelectorAll('.bar')]
     tmp.querySelector('.types')?.remove()
     add(tmp)
     bars.forEach(add)
     textLine(`已排除 ${num(r.notifications)} 条系统通知 · ${num(r.duplicates)} 条重复消息`)
   }else if(id==='ranking'){
     ranking(tmp,d)
     await Promise.all(Array.from(tmp.querySelectorAll('.rank img'),decodePortrait))
     tmp.querySelector('details')?.querySelector('summary')?.remove()
     const details=tmp.querySelector('details')
     if(details)details.replaceWith(...details.children)
     Array.from(tmp.children).forEach(add)
   }else if(id==='keywords'){
     keywords(tmp,d)
     const cloud=tmp.querySelector('.cloud')
     if(!cloud){add(tmp);continue}
     Array.from(cloud.children).slice(24).forEach(n=>n.remove())
     add(cloud)
     while(cloud.offsetHeight>420&&cloud.childElementCount>1)cloud.lastChild.remove()
     Array.from(tmp.querySelectorAll('.word')).forEach(add)
   }else{
     if(!d.values?.some(Boolean)){box.innerHTML=empty;continue}
     const daily=id==='calendar'&&d.unit==='day'
     const limit=daily?224: d.unit==='day'?90:d.unit==='week'?52:36
     for(let i=0;i<d.values.length;i+=limit){
       const values=d.values.slice(i,i+limit)
       let at=start
       if(d.unit==='day')at+=i*day
       if(d.unit==='week'&&i)at+=(7*i-monday(start))*day
       if(d.unit==='month'&&i){let t=new Date(start);at=t.setUTCMonth(t.getUTCMonth()+i,1)}
       const figure=document.createElement('div')
       if(box.offsetTop+box.offsetHeight>635)next()
       box.append(figure)
       plot(figure,{unit:d.unit,values},id,at,end)
       let lines
       if(daily){
         lines=values.map((v,j)=>[iso(at+j*day),num(v)])
         figure.prepend(document.createTextNode(iso(at)+' — '+iso(at+(values.length-1)*day)))
       }else{
         const chart=charts.at(-1)
         if(!chart||!figure.querySelector('.chart svg'))throw Error('图表加载失败')
         chart.setOption({animation:false,dataZoom:[]},{replaceMerge:['dataZoom']})
         lines=chart.getOption().xAxis[0].data.map((label,j)=>[label,num(values[j])])
         figure.querySelector('details')?.remove()
       }
       if(box.offsetTop+box.offsetHeight>1048)throw Error('图表超出页面')
       const cols=d.unit==='week'?2:3
       for(let j=0;j<lines.length;j+=cols){
         const row=document.createElement('div')
         row.className='figures'+(cols===2?' weeks':'')
         row.innerHTML=lines.slice(j,j+cols).map(([x,y])=>`<span>${safe(x)}<b>${y}</b></span>`).join('')
         add(row)
       }
     }
   }
 }
 if(!pages.length)throw Error('未选择可导出的章节')
 pages.forEach((page,i)=>{
   if(!page.classList.contains('front'))page.insertAdjacentHTML('beforeend',`<footer><span>忆尘 Dustoria　·　群聊报告</span><span>${pad(i+1)} / ${pad(pages.length)}</span></footer>`)
   if(page.scrollWidth>795||page.scrollHeight>1123)throw Error('内容超出页面，无法完整导出')
 })
 await document.fonts.ready
 await Promise.all(Array.from(main.querySelectorAll('img'),img=>img.decode().catch(()=>img.remove())))
 await new Promise(ok=>requestAnimationFrame(()=>requestAnimationFrame(ok)))
 return {height:main.offsetHeight,pages:pages.length}
}
