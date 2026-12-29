import {createHmac} from 'node:crypto'

export const limits = {
  free: {transcribe:10,translate:3,course:3,tutor:10,listen:10,feedback:5},
  premium: {transcribe:100,translate:30,course:30,tutor:100,listen:100,feedback:50}
}
export function isReviewer(identity) {
  const hash=process.env.REVIEWER_HASH
  return !!hash && /^[a-f0-9]{64}$/.test(hash) && identity.emailKey===hash
}
export function sandboxFor(identity) {
  return process.env.RC_ALLOW_SANDBOX==='true' && !!process.env.RC_TESTER_HASH &&
    identity.emailKey===process.env.RC_TESTER_HASH
}
export function enabledFor(identity) {
  if(process.env.RC_PRODUCTION==='true' && typeof identity.sub==='string' && identity.sub.length>0)return true
  const tester=process.env.RC_TESTER_HASH
  return isReviewer(identity) || !!tester && identity.emailKey===tester
}
export function billingId(sub) {
  const salt=process.env.BILLING_ID_SECRET
  if (!salt || salt.length<32 || !process.env.PGHOST || !process.env.RC_SERVER_KEY) return null
  return createHmac('sha256',salt).update(sub).digest('hex')
}
export function hasPremium(subscriber, now=Date.now(), sandbox=false) {
  const grant=subscriber?.entitlements?.premium
  if(grant?.product_identifier?.split(':')[0] !== 'skillsprout_premium')return false
  const plan=subscriber.subscriptions?.[grant.product_identifier]
  return plan?.store==='play_store' && !plan.refunded_at &&
    (plan.is_sandbox===false || (sandbox && plan.is_sandbox===true)) &&
    (Date.parse(grant.expires_date)>now || Date.parse(grant.grace_period_expires_date)>now)
}
export async function premium(id,allowSandbox=false) {
  const res=await fetch('https://api.revenuecat.com/v1/subscribers/'+encodeURIComponent(id),{
    headers:{Authorization:'Bearer '+process.env.RC_SERVER_KEY},signal:AbortSignal.timeout(7000)
  })
  if(!res.ok)throw Error('Billing unavailable')
  return hasPremium((await res.json()).subscriber,Date.now(),allowSandbox)
}
