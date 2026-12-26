import {mkdirSync, readdirSync, writeFileSync, unlinkSync, readFileSync} from 'node:fs'
import {join} from 'node:path'
import {createHash,randomUUID} from 'node:crypto'
import {fileURLToPath} from 'node:url'

const digest=s=>createHash('sha256').update(s).digest('hex')
export const emailKey=email=>digest(email.trim().toLowerCase())
const filePattern=/^[a-f0-9]{64}-([0-9]+)-[a-f0-9-]+\.json$/
export function queue(dir=process.env.REPORT_DIR || fileURLToPath(new URL('../.reports/',import.meta.url))){
 const files=()=> {
   mkdirSync(dir,{recursive:true,mode:0o700})
   return readdirSync(dir).filter(f=>filePattern.test(f))
 }
 const remove=f=>unlinkSync(join(dir,f))
 return {
  add(identity,{reason,excerpt}){
   if(!['Unsafe or offensive','Incorrect or misleading','Privacy concern','Other'].includes(reason) ||
     typeof excerpt!=='string'||!excerpt.trim()||excerpt.length>2000)throw Error('Invalid report')
   const key=digest(identity.sub)
   if(files().filter(f=>f.startsWith(key+'-')).length>=100)throw Error('Report limit')
   writeFileSync(join(dir,key+'-'+Date.now()+'-'+randomUUID()+'.json'),
     JSON.stringify({reason,excerpt,emailKey:identity.emailKey}),{flag:'wx',mode:0o600})
  },
  erase(sub){for(const f of files())if(f.startsWith(digest(sub)+'-'))remove(f)},
  eraseVerifiedEmail(email){
    if(!email?.includes('@'))throw Error('Verified email required')
    for(const f of files())if(JSON.parse(readFileSync(join(dir,f),'utf8')).emailKey===emailKey(email))remove(f)
  },
  purge(now=Date.now()){for(const f of files())if(Number(f.match(filePattern)[1])<=now-30*86400000)remove(f)}
 }
}
if(process.argv[1]===fileURLToPath(import.meta.url)&&process.argv[2]==='--verified-deletion'){
 let email=''
 for await(const chunk of process.stdin)email+=chunk
 queue().eraseVerifiedEmail(email)
}
