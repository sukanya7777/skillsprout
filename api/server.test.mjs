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
