import test from 'node:test'
import assert from 'node:assert/strict'
import {enabledFor,hasPremium,billingId,limits} from './premium.mjs'
const now=Date.parse('2026-12-01T00:00:00Z')
const future='2027-01-01T00:00:00Z',past='2026-11-01T00:00:00Z'
function account(id='skillsprout_premium:monthly',plan={},grant={}){
 return {entitlements:{premium:{product_identifier:id,expires_date:future,...grant}},
 subscriptions:{[id]:{store:'play_store',is_sandbox:false,...plan}}}
}
test('accept only active Play Premium plans',()=>{
 for(const plan of ['monthly','yearly'])assert.ok(hasPremium(account('skillsprout_premium:'+plan),now))
 assert.ok(hasPremium(account('skillsprout_premium'),now))
 assert.ok(!hasPremium({},now))
 assert.ok(!hasPremium(account('other'),now))
 for(const entry of [{store:'test_store'},{refunded_at:past},{is_sandbox:true}])
   assert.ok(!hasPremium(account(undefined,entry),now))
 assert.ok(hasPremium(account(undefined,{is_sandbox:true}),now,true))
 assert.ok(!hasPremium(account(undefined,{}, {expires_date:past}),now))
 assert.ok(hasPremium(account(undefined,{}, {expires_date:past,grace_period_expires_date:future}),now))
})
test('billing is opt-in and isolates accounts',()=>{
 delete process.env.BILLING_ID_SECRET
 assert.equal(billingId('one'),null)
 Object.assign(process.env,{BILLING_ID_SECRET:'x'.repeat(32),PGHOST:'test',RC_SERVER_KEY:'test'})
 assert.equal(billingId('one'),billingId('one'))
 assert.notEqual(billingId('one'),billingId('two'))
 assert.equal(limits.free.course,3)
 for(const key of Object.keys(limits.free))assert.ok(limits.premium[key]>limits.free[key])
})

test('internal rollout checks the verified email hash',()=>{
 delete process.env.RC_TESTER_HASH
 assert.equal(enabledFor({}),false)
 process.env.RC_TESTER_HASH='tester'
 assert.equal(enabledFor({emailKey:'someone'}),false)
 assert.equal(enabledFor({emailKey:'tester'}),true)
})

test('production opens the paywall but limits sandbox access to the tester',async()=>{
 const {sandboxFor}=await import('./premium.mjs')
 Object.assign(process.env,{RC_PRODUCTION:'true',RC_ALLOW_SANDBOX:'true',RC_TESTER_HASH:'tester'})
 assert.equal(enabledFor({sub:'ordinary'}),true)
 assert.equal(enabledFor({}),false)
 assert.equal(sandboxFor({sub:'ordinary'}),false)
 assert.equal(sandboxFor({emailKey:'tester'}),true)
 process.env.RC_ALLOW_SANDBOX='false'
 assert.equal(sandboxFor({emailKey:'tester'}),false)
})
