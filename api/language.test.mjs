import test from 'node:test'
import assert from 'node:assert/strict'
import {validAudio,transcribe,validPair,translate} from './language.mjs'
import {validate} from './server.mjs'

test('only supported cross-language requests are allowed',()=>{
 for(const lang of 'hi te ta bn gu kn ml mr pa od'.split(' ')){
   assert.ok(validPair('en',lang)&&validPair(lang,'en'))
 }
 for(const pair of [['hi','te'],['en','en'],['en','fr'],['en',null]])assert.ok(!validPair(...pair))
})
test('voice clips are strictly bounded and wrapped as 16 kHz mono WAV',async()=>{
 for(const value of ['',null,'????',Buffer.alloc(8001).toString('base64'),Buffer.alloc(480002).toString('base64')])assert.ok(!validAudio(value))
 const audio=Buffer.alloc(32000).toString('base64')
 const result=await transcribe(audio,async(url,{body})=>{
   assert.equal(url,'https://api.sarvam.ai/speech-to-text')
   assert.equal(body.get('model'),'saaras:v4')
   assert.equal(body.get('mode'),'transcribe')
   const wav=Buffer.from(await body.get('file').arrayBuffer())
   assert.equal(wav.length,32044)
   assert.equal(wav.readUInt32LE(24),16000)
   assert.equal(wav.readUInt16LE(22),1)
   return Response.json({transcript:'  ఫోటోగ్రఫీ  '})
 })
 assert.equal(result,'ఫోటోగ్రఫీ')
 for(const transcript of ['',null,'a'.repeat(201)])await assert.rejects(transcribe(audio,async()=>Response.json({transcript})))
})
test('Mayura preserves answer indexes and source when line breaks disappear',async()=>{
 const rows=Array.from({length:7},(_,i)=>['title','body','question','one','two','three',i%3,'reason','task'])
 const original=structuredClone(rows)
 const output=await translate(rows,'en','te',async(url,{body})=>{
   const data=JSON.parse(body)
   assert.equal(url,'https://api.sarvam.ai/translate')
   assert.equal(data.model,'mayura:v1')
   assert.equal(data.target_language_code,'te-IN')
   assert.ok(data.input.length<=1000)
   return Response.json({translated_text:'తెలుగు '+data.input.replaceAll('\n',' ')})
 })
 validate(output)
 assert.deepEqual(rows,original)
 for(const [i,row] of output.entries()){
   assert.equal(row[6],i%3)
   assert.equal(row[3],'తెలుగు one')
 }
 await assert.rejects(translate(rows,'en','hi',async()=>new Response('',{status:503})))
})
