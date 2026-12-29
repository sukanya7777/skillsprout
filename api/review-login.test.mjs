import test from 'node:test'
import assert from 'node:assert/strict'
import {randomBytes,createHash} from 'node:crypto'
import {reviewAccess} from './review-login.mjs'
import {isReviewer} from './premium.mjs'
const email='reviewer@example.invalid'
const hash=s=>createHash('sha256').update(s).digest('hex')
process.env.REVIEWER_HASH=hash(email)
const password=randomBytes(24).toString('hex')
let now=Date.now(),cfg={hash:hash(password),until:now+86400000}
const auth=reviewAccess(()=>cfg,()=>now)
test('only the exact reviewer account and correct password work',()=>{
 for(const other of ['','other@example.invalid',email+'.example',email.replace('@','+test@'),null])assert.equal(auth.login({email:other,password}),null)
 assert.equal(auth.login({email,password:'invalid'}),null)
 const {token}=auth.login({email,password})
 assert.equal(isReviewer(auth.verify(token)),true)
 assert.equal(auth.verify(token).sub,'skillsprout-review-only')
 assert.throws(()=>auth.verify(token+'x'))
 auth.logout(token);assert.throws(()=>auth.verify(token))
})
test('rotation, session timeout, disable and expiry revoke sessions',()=>{
 const issue=()=>auth.login({email,password}).token
 const t=issue();now+=14401000;assert.throws(()=>auth.verify(t))
 const u=issue();cfg.hash=hash('changed');assert.throws(()=>auth.verify(u))
 cfg.hash=hash(password);const v=issue();const saved=cfg;cfg=null
 assert.throws(()=>auth.verify(v));assert.equal(auth.login({email,password}),null)
 cfg=saved;const w=issue();now=cfg.until;assert.throws(()=>auth.verify(w));assert.equal(auth.enabled(),false)
})
