// Run through stdin in /srv/api. Only print stage names and safe metadata.
import {service} from './server.mjs'
import {screen} from './safety.mjs'
const text='Level: Beginner. Goal: నాకు మొబైల్లో మంచి ఫోటోలు తీయడం నేర్చుకోవాలని ఉంది.'
let stage='input safety'
async function probe(...args){
 const r=await fetch(...args)
 console.log(stage,'HTTP',r.status)
 if(r.ok){
  const choice=(await r.clone().json()).choices?.[0]
  console.log('finish', ['length','stop','content_filter'].includes(choice?.finish_reason)?choice.finish_reason:'other')
 }
 return r
}
try{
 await screen(text,probe)
 stage='course generation'
 const {value}=await service('course',{text,lang:'te'},probe)
 stage='output safety'
 await screen(JSON.stringify(value),probe)
 console.log('Lessons with Telugu in title, explanation and question:',value.filter(row=>row.slice(0,3).every(v=>/[ఀ-౿]/u.test(v))).length,'of 7')
}catch(e){
 console.log('Failed at',stage, ['Invalid course','Empty response','Blocked','Safety incomplete response','Safety response truncated','Model unavailable'].includes(e.message)?e.message:e.name)
 process.exitCode=1
}
