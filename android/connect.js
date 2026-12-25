let backend=localStorage.getItem('backend')||''
const setup=$('setup'),endpoint=$('endpoint'),feedback=$('feedback')
endpoint.value=backend
$('mode').onclick=()=>setup.showModal()
$('offline').onclick=()=>{localStorage.removeItem('backend');location.reload()}
async function connect(){
 const host=endpoint.value.trim().replace(/\/$/,'')
 if(!/^https:\/\/[a-z0-9.-]+$/i.test(host)){
   feedback.textContent='Enter an HTTPS origin without a path.'
   return
 }
 feedback.textContent='Connecting…'
 try{
   const r=await fetch(host+'/status',{signal:AbortSignal.timeout(65000)})
   if(!r.ok||!(await r.json()).live)throw Error()
   localStorage.setItem('backend',host)
   backend=host
   live=true
   setup.close()
   $('mode').textContent='Sarvam · Settings'
   $('mic').hidden=$('extras').hidden=false
   $('status').textContent='Speak for up to 25 seconds.'
 }catch{feedback.textContent='Server unavailable or missing its Sarvam key. Try again or use practice.'}
}
$('connect').onclick=connect
if(backend)connect()
