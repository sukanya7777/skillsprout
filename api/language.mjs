const mayura=new Set('en hi te ta bn gu kn ml mr pa od'.split(' '))
export function validPair(from,to){
  return mayura.has(from) && mayura.has(to) && (from==='en')!==(to==='en')
}
const headers=()=>({'api-subscription-key':process.env.SARVAM_API_KEY})
export function validAudio(audio){
  if(typeof audio!=='string'||audio.length>640000||!/^[a-zA-Z0-9+/]+={0,2}$/.test(audio))return false
  const n=Buffer.byteLength(audio,'base64')
  return n>=8000&&n<=480000&&n%2===0
}
export async function transcribe(audio,send=fetch){
  if(!validAudio(audio))throw Error('Invalid recording')
  const pcm=Buffer.from(audio,'base64')
  const wav=Buffer.alloc(44)
  wav.write('RIFF');wav.writeUInt32LE(36+pcm.length,4);wav.write('WAVEfmt ',8)
  wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22)
  wav.writeUInt32LE(16000,24);wav.writeUInt32LE(32000,28)
  wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34)
  wav.write('data',36);wav.writeUInt32LE(pcm.length,40)
  const body=new FormData()
  body.set('model','saaras:v4');body.set('mode','transcribe')
  body.set('file',new Blob([wav,pcm],{type:'audio/wav'}),'goal.wav')
  const response=await send('https://api.sarvam.ai/speech-to-text',{method:'POST',headers:headers(),body,signal:AbortSignal.timeout(30000)})
  if(!response.ok)throw Error('Speech unavailable')
  const text=(await response.json()).transcript
  if(typeof text!=='string'||!text.trim()||text.trim().length>200)throw Error('Repeat a short goal')
  return text.trim()
}

export async function translate(rows,from,to,send=fetch){
  if(!validPair(from,to))throw Error('Unsupported pair')
  const signal=AbortSignal.timeout(68000)
  async function request(input){
    const r=await send('https://api.sarvam.ai/translate',{
      method:'POST',signal,headers:{...headers(),'Content-Type':'application/json'},
      body:JSON.stringify({input,model:'mayura:v1',source_language_code:from+'-IN',target_language_code:to+'-IN'})
    })
    if(!r.ok)throw Error('Translation unavailable')
    const result=(await r.json()).translated_text
    if(typeof result!=='string'||!result.trim())throw Error('Invalid translation')
    return result.trim()
  }
  const translated=rows.map(row=>row.slice())
  const queue=[]
  for(const row of translated){
    const fields=[0,1,2,3,4,5,7,8]
    let group=[]
    for(const i of fields){
      row[i]=row[i].replace(/\s+/g,' ').trim()
      if(group.map(j=>row[j]).join('\n').length+1+row[i].length>1000&&group.length){
        queue.push({row,group});group=[]
      }
      group.push(i)
    }
    queue.push({row,group})
  }
  async function worker(){
    while(queue.length){
      const {row,group}=queue.shift()
      const output=await request(group.map(i=>row[i]).join('\n'))
      const lines=output.split(/\n+/).map(line=>line.trim()).filter(Boolean)
      if(lines.length===group.length)group.forEach((index,i)=>row[index]=lines[i])
      else for(const i of group)row[i]=await request(row[i])
    }
  }
  await Promise.all([worker(),worker(),worker()])
  return translated
}
