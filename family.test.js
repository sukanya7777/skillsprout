import test from 'node:test'
import assert from 'node:assert/strict'
import {isCall} from './family.js'
import {sarvam,server} from './server.js'
test('only direct requests for the selected person',()=>{
 for(const phrase of ['CALL Amma!', 'Amma ko call karo','अम्मा को कॉल करो']){
   assert.ok(isCall(phrase,phrase.startsWith('अ')?'अम्मा':'Amma'))
 }
 assert.ok(!isCall('Do not call Amma','Amma'))
 assert.ok(!isCall('Call Akka','Amma'))
})
for(const [path,model,result] of [
 ['translate','sarvam-translate:v1',{translated_text:'hello'}],
 ['speech-to-text','saaras:v3',{transcript:'hello',language_code:'en-IN'}],
 ['text-to-speech','bulbul:v3',{audios:['hello']}]
])test(path,async()=>{
 const response=await sarvam(path,JSON.stringify({text:'Hi',from:'en',to:'te'}),async(url,{body})=>{
   assert.equal(url,'https://api.sarvam.ai/'+path)
   if(typeof body==='string'){
     assert.equal(JSON.parse(body).target_language_code,'te-IN')
     assert.equal(JSON.parse(body).model,model)
   }else{
     assert.equal(body.get('model'),model)
     assert.ok(body.get('file').size)
   }
   return Response.json(result)
 })
 assert.equal(response.value,'hello')
})
test('only serve public files',()=>{
 function request(url){
  let code=200
  server.emit('request',{url,headers:{}},{setHeader(){},writeHead(n){code=n;return this},end(){}})
  return code
 }
 assert.equal(request('/'),200)
 assert.equal(request('/.env'),404)
 assert.equal(request('/server.js'),404)
 assert.equal(request('/translate'),403)
})
import {languages} from './family.js'
test('22 scheduled languages plus English',async()=>{
 assert.equal(Object.keys(languages).length,23)
 for(const to of Object.keys(languages)){
   await sarvam('translate',JSON.stringify({text:'test',from:to==='en'?'te':'en',to}),async(url,{body})=>{
     assert.equal(JSON.parse(body).target_language_code,to+'-IN')
     return Response.json({translated_text:'example'})
   })
 }
})
for(const [route,model,extra,result] of [
 ['v2/chat/completions','sarvam-105b',{}, {choices:[{message:{content:'draft'}}]}],
 ['v2/chat/completions','sarvam-105b-conversations',{idea:true},{choices:[{message:{content:'draft'}}]}],
 ['translate','mayura:v1',{casual:true},{translated_text:'draft'}],
 ['v2/systemone','sarvam-prism',{}, {answers:{sensitive:{noul:0.8}}}],
 ['v2/dictate',null,{}, {text:'draft',transcript:'raw'}]
])test(model||route,async()=>{
 const data=await sarvam(route,JSON.stringify({text:'hello',from:'en',to:'te',...extra}),async(url,{body})=>{
   assert.ok(url.endsWith('/'+route))
   if(model)assert.equal(JSON.parse(body).model,model)
   else assert.ok(body.get('file').size)
   return Response.json(result)
 })
 assert.equal(data.score??data.value,model==='sarvam-prism'?0.8:'draft')
})
