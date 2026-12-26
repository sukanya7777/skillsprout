import test from 'node:test'
import assert from 'node:assert/strict'
import {runInNewContext} from 'node:vm'
import {code} from './template.mjs'
import {createHash} from 'node:crypto'
const exports={}
runInNewContext(code,{exports,require:()=>({createHash}),process:{env:{}}})
const event={requestContext:{http:{method:'POST',sourceIp:'192.0.2.9'}},headers:{'content-type':'application/json'},rawPath:'/api/course',body:JSON.stringify({text:'pottery',lang:'te'})}
test('quota precedes the model call and stores no plain IP',async()=>{
  let reserved=false
  const r=await exports.handle(event,async(day,id,units)=>{
    assert.match(id,/^[a-f0-9]{64}$/)
    assert.equal(units,5)
    reserved=true
  },async()=>'dummy',async()=>({value:reserved}))
  assert.equal(r.statusCode,200)
  assert.deepEqual(JSON.parse(r.body),{value:true})
})
test('reject unwanted origins, malformed input and requests above quota',async()=>{
  let calls=0
  const check=async(e)=> (await exports.handle(e,async()=>{throw {name:'TransactionCanceledException'}},async()=>'dummy',async()=>calls++)).statusCode
  assert.equal(await check({...event,headers:{origin:'https://other.example'}}),403)
  assert.equal(await check({...event,body:'{}'}),400)
  assert.equal(await check(event),429)
  assert.equal(calls,0)
})
