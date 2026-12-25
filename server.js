import {fileURLToPath} from 'node:url'
import http from 'node:http'
import {readFileSync} from 'node:fs'
import {languages} from './family.js'
try { process.loadEnvFile() } catch(e) { if(e.code!=='ENOENT') throw e }
const key=process.env.SARVAM_API_KEY
const files=new Map(['index.html','app.js','family.js','style.css'].map(f=>['/'+f,readFileSync(new URL(f,import.meta.url))]))
export async function sarvam(path,bytes,send=fetch){
 let body, headers={'api-subscription-key':key}
 if(path==='speech-to-text'||path==='v2/dictate'){
   body=new FormData()
   body.set('file',new Blob([bytes],{type:'audio/webm'}),'note.webm')
   if(path==='speech-to-text'){
     body.set('model','saaras:v3')
     body.set('mode','transcribe')
   }
 } else {
   const {text,from,to,casual,idea}=JSON.parse(bytes)
   if(typeof text!=='string'||!text.trim()||text.length>500||!Object.hasOwn(languages,to)) throw Error()
   headers['Content-Type']='application/json'
   const target_language_code=to+'-IN'
   if(path==='translate'&&!Object.hasOwn(languages,from)) throw Error()
   if(path==='v2/systemone'){
     body=JSON.stringify({model:'sarvam-prism',state:text,questions:{
       sensitive:{type:'noul',instructions:'Does this note contain a password, one-time code, bank credentials or a card number?'}
     }})
   }else if(path==='v2/chat/completions'){
     const task=idea?'Ask one short, affectionate question about a childhood memory to start a family call.':
       'Rewrite this family note warmly. Preserve all facts and commitments. Never add details.'
     body=JSON.stringify({model:idea?'sarvam-105b-conversations':'sarvam-105b',
       messages:[{role:'system',content:task+' Output only the note in '+languages[to]+' ('+target_language_code+'), under 350 characters.'},
       {role:'user',content:text}]})
   }else if(path==='translate'&&casual&&from==='en'){
     body=JSON.stringify({model:'mayura:v1',input:text,source_language_code:'en-IN',target_language_code,mode:'modern-colloquial'})
   }else body=JSON.stringify(path==='translate'?
     {model:'sarvam-translate:v1',input:text,source_language_code:from+'-IN',target_language_code}:
     {model:'bulbul:v3',speaker:'shubh',text,target_language_code})
 }
 const response=await send('https://api.sarvam.ai/'+path,{method:'POST',headers,body,signal:AbortSignal.timeout(30000)})
 if(!response.ok) throw Error()
 const data=await response.json()
 if(path==='v2/systemone'){
   const score=data.answers?.sensitive?.noul
   if(typeof score!=='number')throw Error()
   return {score}
 }
 const value=data.choices?.[0]?.message?.content||data.text||data.transcript||data.translated_text||data.audios?.[0]
 if(!value) throw Error()
 return {value,lang:data.language_code?.split('-')[0]}
}
// A single-instance demo server. Bound paid calls even if clients forge their origin.
const maxPerHour=Number(process.env.SARVAM_HOURLY_LIMIT||100)
let used=0, reset=Date.now()+3600000
export const server=http.createServer(async(req,res)=>{
 if(req.headers.origin==='https://appassets.androidplatform.net'){
   res.setHeader('Access-Control-Allow-Origin',req.headers.origin)
   res.setHeader('Access-Control-Allow-Headers','Content-Type, X-Granny')
   res.setHeader('Access-Control-Allow-Methods','GET, POST, OPTIONS')
   res.setHeader('Vary','Origin')
   if(req.method==='OPTIONS')return res.writeHead(204).end()
 }
 const path=req.url==='/'?'/index.html':req.url
 if(files.has(path)){
   res.setHeader('Content-Type',({js:'text/javascript',html:'text/html',css:'text/css'})[path.split('.')[1]]+'; charset=utf-8')
   return res.end(files.get(path))
 }
 res.setHeader('Content-Type','application/json')
 const fail=n=>res.writeHead(n).end('{}')
 if(path==='/status') return res.end(JSON.stringify({live:Boolean(key)}))
 if(!['/v2/dictate','/v2/chat/completions','/v2/systemone','/translate','/speech-to-text','/text-to-speech'].includes(path)) return fail(404)
 if(req.method!=='POST'||req.headers['x-granny']!=='1') return fail(403)
 if(!key) return fail(503)
 if(Date.now()>=reset){used=0;reset=Date.now()+3600000}
 if(!Number.isSafeInteger(maxPerHour)||used>=maxPerHour)return fail(429)
 used++
 try{
   let size=0, chunks=[]
   for await(const b of req){
     if((size+=b.length)>2000000) return fail(413)
     chunks.push(b)
   }
   res.end(JSON.stringify(await sarvam(path.slice(1),Buffer.concat(chunks))))
 }catch{fail(502)}
})
if(process.argv[1]===fileURLToPath(import.meta.url))
 server.listen(process.env.PORT||3210,process.env.HOST||'127.0.0.1',()=>console.log('Hey Granny on port',server.address().port))
