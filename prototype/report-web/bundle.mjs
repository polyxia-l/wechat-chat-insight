import {readFileSync,writeFileSync} from 'node:fs'
const read=p=>readFileSync(p,'utf8')
const sample=process.argv.includes('--template')?null:JSON.parse(read('data/demo-report.json'))
const production=process.argv.includes('--template')
const preview=!production&&!process.argv.includes('--clean')
const json=x=>JSON.stringify(x).replaceAll('<','\\u003c')
const license=['../../LICENSE','echarts/LICENSE','echarts/NOTICE','echarts/licenses/LICENSE-d3','zrender/LICENSE','tslib/LICENSE.txt'].map(p=>p+'\n'+read(p.startsWith('.')?p:'node_modules/'+p)).join('\n')
writeFileSync(production?'../../assets/group_report.html':preview?'index.html':'sample.html',`<!DOCTYPE html>
<html lang="zh-CN"><meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data: blob:; base-uri 'none'; form-action 'none'">
<title>EchoTrace · 群聊报告</title>
<style>${read('report.css')}${read('journey.css')}</style>
<body><header><a href="#cover" class="brand"><svg width="34" height="34" viewBox="0 0 36 36" aria-hidden="true"><path fill="var(--pop)" d="M4 31L6 24A15 14 0 1 1 14 29Z"/><path d="M8 17h3l2-6 4 13 3-16 3 12 2-3h4" fill="none" stroke="white" stroke-linejoin="round" stroke-width="2.2"/></svg>EchoTrace</a>
<span id="progress"></span>
${preview?'<button id="options"><svg width="18" height="18" viewBox="0 0 20 20" stroke="currentColor" fill="none" stroke-width="1.6"><path d="M1 6h5m4 0h9M1 14h9m4 0h5"/><circle cx="8" cy="6" r="2"/><circle cx="12" cy="14" r="2"/></svg>预览设置</button>':''}
</header>
<main tabindex="-1"></main>
<template id="art">${read('landscape.svg')}</template>
<script type="application/json" id="report">${production?'__REPORT_DATA__':json(sample)}</script>
<script type="application/json" id="licenses">${json(license)}</script>
<script>${read('node_modules/echarts/dist/echarts.min.js').replace(/<\/script/gi,'<\\/script')}</script>
<script>${read('report.js')}</script><script>${production?read('journey.js').replace('虚构数据示例','本地生成 · EchoTrace'):read('journey.js')}</script>
${preview?`<dialog></dialog><script id="ranges" type="application/json">${json(JSON.parse(read('data/ranges.json')))}</script><script>${read('preview.js')}</script>`:''}
</body></html>`)

