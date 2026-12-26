import {readFileSync,writeFileSync} from 'node:fs'
const {pages,email,updated,operator}=JSON.parse(readFileSync('assets/legal.json'))
const safe=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;')
for(const [slug,{title,sections}] of Object.entries(pages)){
 const deletion=slug==='delete-account'
 const mail='<a class="contact" href="mailto:'+email+(deletion?'?subject=Delete%20my%20SkillSprout%20account':'')+'">'+(deletion?'Request deletion by email':'Contact support')+'</a>'
 const html=`<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title} · SkillSprout</title>
<style>
body{margin:0;background:#faf8ef;font:17px/1.6 system-ui;color:#192f28}main{max-width:43rem;margin:auto;padding:32px 6vw 70px}
header,nav{display:flex;align-items:center;flex-wrap:wrap;gap:16px}header{font-size:24px;font-weight:800}
img{border-radius:50%}a{color:#124c39;text-underline-offset:4px}h1{font:700 clamp(32px,6vw,52px)/1.12 Georgia;margin-bottom:10px}
h2{font-size:21px;margin:28px 0 6px}p{margin:0 0 18px}nav{border-top:1px solid #bccabb;margin-top:32px;padding-top:20px}
.contact{background:#124c39;color:white;border-radius:14px;padding:12px 18px;display:inline-block;font-weight:600;text-decoration:none}
</style><main><header><img src="icon.png" alt="" width="54" height="54">SkillSprout</header>
<h1>${title}</h1><p>Operated by ${safe(operator)}<br>Updated ${updated}</p>
${sections.map(([heading,text],i)=>'<h2>'+safe(heading)+'</h2><p>'+safe(text)+'</p>'+(deletion&&i===1?mail:'')).join('\n')}
<h2>Contact SkillSprout</h2><p>${email}</p>${deletion?'<a href="https://myaccount.google.com/connections">Manage Google connections</a>':mail}
<nav>${Object.entries(pages).filter(([key])=>key!==slug).map(([key,v])=>'<a href="'+key+'.html">'+v.title+'</a>').join(' ')}<a href="./">Open SkillSprout</a></nav></main></html>\n`
 const path='web/'+slug+'.html'
 if(process.argv.includes('--check')){if(readFileSync(path,'utf8')!==html)throw Error('Regenerate '+path)}
 else writeFileSync(path,html)
}
