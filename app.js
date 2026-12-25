import {languages,spoken,isCall,sample} from './family.js'
const $=id=>document.getElementById(id)
const [from,to,note,panel,person,phone,listen,ok,status,mic]=
 ['from','to','note','panel','person','phone','listen','ok','status','mic'].map($)
let family=JSON.parse(localStorage.getItem('hey-granny')||'null')||
 ['Ammamma','Nanna','Akka'].map(name=>({name,phone:''}))
let current=family[0],live=false,recorder,audio,action
for(const [code,label] of Object.entries(languages)){
 for(const el of [from,to]) el.add(new Option(label,code))
}
function render(){
 $('people').replaceChildren()
 for(const entry of family){
   const button=document.createElement('button'),avatar=document.createElement('b')
   avatar.textContent=entry.name[0]
   avatar.ariaHidden='true'
   button.append(avatar,entry.name)
   button.setAttribute('aria-pressed',entry===current)
   button.onclick=()=>{current=entry;render()}
   $('people').append(button)
 }
 to.value=current.language||'te'
 $('call').textContent='Call '+current.name
 $('title').textContent='A note for '+current.name
 $('last').textContent=current.last?'Last spoke on '+current.last:'No calls logged for '+current.name+' yet'
}
function save(){
 localStorage.setItem('hey-granny',JSON.stringify(family))
 render()
}
to.onchange=()=>{current.language=to.value;save()}
$('log').onclick=()=>{current.last=new Date().toLocaleDateString('en-IN',{dateStyle:'medium'});save()}
function show(title,body,label,fn,edit=false,play=false){
 $('heading').textContent=title
 $('preview').textContent=body
 $('fields').hidden=!edit
 phone.disabled=person.disabled=!edit
 listen.hidden=!play
 ok.textContent=label
 action=fn
 panel.showModal()
}
panel.querySelector('form').onsubmit=e=>{
 if(e.submitter!==ok)return
 e.preventDefault()
 panel.close()
 action()
}
panel.onclose=()=>{audio?.pause();}
function edit(next){
 person.value=current.name
 person.required=true
 phone.value=current.phone
 phone.required=!!next
 show('Edit '+current.name,'Use a number you know. '+(next?'A number is needed to continue.':''+(next?'A number is required to continue.':'Leave blank for practice.')+'')+'','Save',()=>{
   if(!person.value.trim())return
   if(person.value.trim()!==current.name||phone.value!==current.phone) delete current.last
   current.name=person.value.trim()
   current.phone=phone.value
   save()
   next?.()
 },true)
}
$('edit').onclick=()=>edit()
function call(){
 if(!current.phone)return edit(call)
 show('Call '+current.name+'?',current.phone,'Open dialler',()=>location.href='tel:'+current.phone)
}
$('call').onclick=call
$('sample').onclick=()=>{
 from.value='en'
 to.value='te'
 note.value=sample.en
 status.textContent='Tap Review message to see the Telugu version.'
}
async function api(path,body){
 const r=await fetch('/'+path,{method:'POST',headers:{'x-granny':'1'},body:body instanceof Blob?body:JSON.stringify(body)})
 if(!r.ok)throw Error()
 return r.json()
}
function busy(on){
 document.querySelectorAll('main button,select,textarea,details input').forEach(el=>el.disabled=on)
}
async function review(text,lang){
 let warning=''
 if(live){
   busy(true)
   status.textContent='Checking for sensitive details…'
   try{
     const {score}=await api('v2/systemone',{text,to:lang})
     if(score>=0.5)warning='Possible private information. Check before sharing. '
   }catch{warning='Privacy check unavailable. '}
   finally{busy(false);status.textContent=''}
 }
 listen.textContent='▶ Listen'
 listen.onclick=async()=>{
   listen.disabled=true
   try{
     if(live){
       const {value}=await api('text-to-speech',{text,to:lang})
       if(!panel.open||$('preview').textContent!==text)return
       audio?.pause()
       audio=new Audio('data:audio/wav;base64,'+value)
       await audio.play()
     }
   }catch{listen.textContent='Voice unavailable · retry'}
   finally{listen.disabled=false}
 }
 show(warning+'For '+current.name+' · '+(current.phone||'practice'),text,current.phone?'Open WhatsApp':'Add number to share',()=>{
   if(!current.phone)return edit(()=>review(text,lang))
   window.open('https://wa.me/'+current.phone.replace('+','')+'?text='+encodeURIComponent(text),'_blank','noopener')
 },false,live&&spoken.includes(lang))
}
$('review').onclick=async()=>{
 const text=note.value.trim()
 if(!text)return status.textContent='Write a note or try the sample.'
 if(isCall(text,current.name))return call()
 let result=text
 status.textContent=''
 if(from.value!==to.value){
   if(!live){
     if(sample[from.value]!==text||!sample[to.value])return status.textContent='Practice supports the sample in English, Telugu and Hindi. Choose matching languages for your own note.'
     result=sample[to.value]
   }else{
     busy(true)
     status.textContent='Translating…'
     try{
       result=(await api('translate',{text,from:from.value,to:to.value,casual:$('casual').checked&&spoken.includes(to.value)})).value
       status.textContent=''
     }catch{return status.textContent='Translation failed. Your original note is still here.'}
     finally{busy(false)}
   }
 }
 review(result,to.value)
}
mic.onclick=async()=>{
 if(recorder?.state==='recording')return recorder.stop()
 let stream
 busy(true)
 try{
   stream=await navigator.mediaDevices.getUserMedia({audio:true})
   const rec=recorder=new MediaRecorder(stream,{mimeType:'audio/webm'})
   const chunks=[]
   rec.ondataavailable=e=>chunks.push(e.data)
   const timer=setTimeout(()=>{if(rec.state==='recording')rec.stop()},25000)
   rec.onstop=async()=>{
     clearTimeout(timer)
     stream.getTracks().forEach(t=>t.stop())
     mic.disabled=true
     $('speak').textContent='Speak'
     status.textContent='Transcribing…'
     try{
       const {value,lang}=await api($('clean').checked?'v2/dictate':'speech-to-text',new Blob(chunks))
       note.value=value
       if(lang==='or')from.value='od';else if(lang==='or')from.value='od';else if(Object.hasOwn(languages,lang))from.value=lang
       status.textContent='Check the language and words before reviewing.'
     }catch{status.textContent='Could not transcribe. Try again or type.'}
     finally{busy(false)}
   }
   rec.start()
   mic.disabled=false
   $('speak').textContent='Stop'
   status.textContent='Listening for up to 25 seconds…'
 }catch{
   stream?.getTracks().forEach(t=>t.stop())
   busy(false)
   status.textContent='Allow microphone access in Chrome, or type your note.'
 }
}
render()
live=location.protocol!=='file:'&&await fetch('/status').then(r=>r.json()).then(r=>r.live).catch(()=>false)
$('mode').textContent=live?'Sarvam configured':'Practice mode'
status.textContent=live?'Speak for up to 25 seconds.':'Text practice · Add a Sarvam key on the server for voice and AI tools.'
mic.hidden=$('extras').hidden=!live
function options(){
 $('casual').parentElement.hidden=from.value!=='en'||to.value==='en'||!spoken.includes(to.value)
}
document.addEventListener('change',options)
document.addEventListener('click',options)
options()
for(const id of ['warm','idea']){
 $(id).onclick=async()=>{
   const idea=id==='idea'
   if(!idea&&!note.value.trim())return status.textContent='Write a note first.'
   busy(true)
   status.textContent='Writing a suggestion…'
   try{
     const {value}=await api('v2/chat/completions',{text:idea?'Start a family call':note.value,to:from.value,idea})
     if(value.length>500)throw Error()
     show('Suggested note',value,'Use this draft',()=>{note.value=value})
     status.textContent=''
   }catch{status.textContent='Suggestion unavailable. You can still write your note.'}
   finally{busy(false)}
 }
}
