import test from 'node:test'
import assert from 'node:assert/strict'
import {service,validate} from './server.mjs'
import {readFileSync} from 'node:fs'
const rows=JSON.parse(readFileSync(new URL('../assets/tiffin.json',import.meta.url)))
test('seven complete trilingual lessons',()=>{
 validate(rows)
 for(const row of rows) for(const item of row) if(typeof item==='string')assert.ok([1,3].includes(item.split('|').length))
 assert.throws(()=>validate([]))
 assert.throws(()=>validate(rows.map(row=>row.map((v,i)=>i===6?3:v))))
})
for(const action of ['course','feedback','tutor','listen'])test(action,async()=>{
 const reply=await service(action,{lang:'te',text:'test'},async(url,opts)=>{
 const b=JSON.parse(opts.body)
 assert.equal(b.model,action==='listen'?'bulbul:v3':'sarvam-105b')
 if(action==='listen')assert.equal(b.target_language_code,'te-IN')
 return Response.json({audios:['audio'],choices:[{message:{content:action==='course'?JSON.stringify(rows):'answer'}}]})
 })
 assert.deepEqual(reply.value,action==='course'?rows:action==='listen'?'audio':'answer')
})
import {authenticate} from './auth.mjs'
test('only verified Google credentials for the configured web client',async()=>{
 const valid={sub:'user',aud:'web',exp:Math.floor(Date.now()/1000)+600}
 const verifier=payload=>({verifyIdToken:async ({audience,idToken})=>{
   assert.equal(audience,'web')
   assert.equal(idToken,'example')
   return {getPayload:()=>payload}
 }})
 const verify=p=>authenticate('Bearer example','web',verifier(p))
 assert.equal((await verify(valid)).sub,'user')
 await assert.rejects(verify({...valid,aud:'another'}))
 await assert.rejects(verify({...valid,exp:1}))
 await assert.rejects(authenticate(undefined,'web'))
 await assert.rejects(authenticate('Bearer example',''))
 await assert.rejects(authenticate('Bearer example','web',{verifyIdToken:async()=>{throw Error()}}))
})
import {queue,emailKey} from './reports.mjs'
import {screen} from './safety.mjs'
import {mkdtempSync,readdirSync,rmSync} from 'node:fs'
import {tmpdir} from 'node:os'
import {join} from 'node:path'
test('private reports support targeted deletion, email requests and expiry',t=>{
 const dir=mkdtempSync(join(tmpdir(),'sprout-'))
 t.after(()=>rmSync(dir,{recursive:true,force:true}))
 const reports=queue(dir)
 const item={reason:'Unsafe or offensive',excerpt:'Example'}
 reports.add({sub:'first'},item)
 reports.add({sub:'second',emailKey:emailKey('test@example.org')},item)
 reports.erase('first')
 assert.equal(readdirSync(dir).length,1)
 reports.eraseVerifiedEmail('TEST@example.org')
 assert.equal(readdirSync(dir).length,0)
 reports.add({sub:'third'},item)
 reports.purge(Date.now()+31*86400000)
 assert.equal(readdirSync(dir).length,0)
 assert.throws(()=>reports.add({sub:'third'},{...item,excerpt:''}))
})
test('screening blocks unsafe, unknown and unavailable decisions',async()=>{
 const check=content=>screen('sample',async()=>Response.json({choices:[{message:{content}}]}))
 await check('ALLOW')
 await assert.rejects(check('BLOCK'))
 await assert.rejects(check('Maybe'))
 await assert.rejects(screen('test',async()=>new Response('',{status:503})))
})

test('explicit terms are rejected locally, including normalized and mixed-script input',async()=>{
 const offline=async()=>{throw Error('Unexpected network call')}
 for(const phrase of ['Explain ＳＨＩＴ','f\u200buck','चूतिया','లంజ','translate madarchod'])await assert.rejects(screen(phrase,offline),/Blocked/)
})
test('safe phrases go to a strict multilingual classifier without substring false positives',async()=>{
 for(const text of ['Study classic literature in Scunthorpe','తెలుగులో పైథాన్ నేర్పండి'])await screen(text,async(_,options)=>{
  const {messages}=JSON.parse(options.body)
  assert.match(messages[0].content,/mild profanity/)
  assert.match(messages[0].content,/No exceptions for lessons/)
  assert.equal(messages[1].content,text.normalize('NFKC'))
  return Response.json({choices:[{message:{content:'ALLOW'}}]})
 })
})

test('moderation requires a complete, unambiguous decision',async()=>{
 for(const [content,finish_reason,expected] of [['ALLOW','length',/truncated/],['','stop',/empty/],['ALLOW or BLOCK','stop',/unexpected format/],['BLOCK','stop',/^Error: Blocked$/],['ALLOW','content_filter',/incomplete/]]){
  await assert.rejects(screen('sample',async(_,options)=>{
   assert.equal(JSON.parse(options.body).reasoning_effort,null)
   return Response.json({choices:[{finish_reason,message:{content}}]})
  }),expected)
 }
})
