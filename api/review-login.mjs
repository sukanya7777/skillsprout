import {readFileSync} from 'node:fs'
import {randomBytes,createHash,timingSafeEqual} from 'node:crypto'
import {emailKey} from './reports.mjs'

const digest = value => createHash('sha256').update(value).digest()
export function reviewAccess(read = () => JSON.parse(readFileSync('/data/reports/.review-access','utf8')), now = Date.now) {
  const reviewer = process.env.REVIEWER_HASH
  const sessions = new Map()
  function config() {
    try {
      const data = read()
      if (typeof reviewer==="string" && /^[a-f0-9]{64}$/.test(reviewer) && process.env.REVIEWER_HASH === reviewer && typeof data.hash==='string' &&
          /^[0-9a-f]{64}$/.test(data.hash) && Number.isSafeInteger(data.until) && data.until>now()) return data
    } catch { /* Missing or unreadable means disabled. */ }
    sessions.clear()
    return null
  }
  function login({email,password}) {
    const cfg=config()
    if (!cfg || typeof email!=='string' || typeof password!=='string' ||
        emailKey(email)!==reviewer || !timingSafeEqual(digest(password),Buffer.from(cfg.hash,'hex'))) return null
    const token='review_'+randomBytes(32).toString('hex')
    const exp=Math.floor(Math.min(now()+4*3600000,cfg.until)/1000)
    if(sessions.size>=32)sessions.delete(sessions.keys().next().value)
    sessions.set(token,{exp,hash:cfg.hash})
    return {token,exp}
  }
  function verify(token) {
    const cfg=config(), s=sessions.get(token)
    if(!cfg || !s || s.hash!==cfg.hash || s.exp*1000<=now()){
      sessions.delete(token)
      throw Error('Invalid reviewer session')
    }
    return {sub:'skillsprout-review-only',exp:s.exp,emailKey:reviewer,temporary:true}
  }
  return {login,verify,enabled:()=>!!config(),logout:token=>sessions.delete(token)}
}
