const panel=$('dialog'),reports=[sample,...JSON.parse($('#ranges').textContent)]
const settings={theme:sample.theme,cover:sample.cover,range:0}
let order=sample.sections.map(s=>s.id)
const disabled=new Set()
function choices(label,key,options){
 return `<label>${label}<select name="${key}">${Object.entries(options).map(([k,v])=>`<option value="${k}">${v}</option>`).join('')}</select></label>`
}
panel.innerHTML=`<h3>预览设置 · 虚构数据</h3>
${choices('主题','theme',{light:'浅色',dark:'深色',ocean:'海蓝'})}
${choices('封面','cover',{classic:'经典',centered:'居中',stripe:'色带'})}
${choices('区间','range',['2026 全年','2026 年 9 至 12 月','2026.12 — 2027.02','2024 闰年'])}
<h4>章节顺序</h4><div></div><button class="cta">查看报告</button>`
function rows(){
 panel.querySelector('div').innerHTML=order.map((id,i)=>`<div class="setting"><label><input type="checkbox" ${disabled.has(id)?'':'checked'} ${!disabled.has(id)&&disabled.size===order.length-1?'disabled':''}> ${names[id]}</label><button aria-label="上移${names[id]}" ${i?'':'disabled'}>↑</button><button aria-label="下移${names[id]}" ${i===order.length-1?'disabled':''}>↓</button></div>`).join('')
 panel.querySelectorAll('.setting').forEach((row,i)=>{
 const id=order[i]
 row.querySelector('input').onchange=e=>{if(e.target.checked)disabled.delete(id);else disabled.add(id);rows()}
 row.querySelectorAll('button').forEach((b,k)=>b.onclick=()=>{
 const j=i+(k?1:-1)
 ;[order[i],order[j]]=[order[j],order[i]]
 rows()
 })
 })
}
rows()
$('#options').onclick=()=>panel.showModal()
panel.querySelector('.cta').onclick=()=>{
 panel.querySelectorAll('select').forEach(s=>settings[s.name]=s.value)
 const {range,theme,cover}=settings,r=reports[range]
 panel.close()
 history.replaceState(null,'',location.href.split('#')[0])
 scrollTo({top:0,behavior:'instant'})
 render({...r,theme,cover,sections:order.filter(id=>!disabled.has(id)).map(id=>r.sections.find(s=>s.id===id))})
}
panel.onclick=e=>{if(e.target===panel&&!panel.matches(':hover'))panel.close()}
