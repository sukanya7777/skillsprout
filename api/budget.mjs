import pg from 'pg'
const pool=process.env.PGHOST ? new pg.Pool({max:4,connectionTimeoutMillis:5000,query_timeout:6000}) : null
let initialized
export async function ready(){
 if(!pool)return
 if(!initialized)initialized=pool.query('CREATE TABLE IF NOT EXISTS usage_daily (day date PRIMARY KEY, units integer NOT NULL)').catch(e=>{initialized=null;throw e})
 await initialized
 await pool.query('SELECT 1')
}
export async function reserve(action){
 if(!pool)return true
 await ready()
 // Aggregate only. No user identifiers, goals or prompts are written here.
 const cost=action==='translate'?8:action==='course'?5:action==='listen'?2:3
 const result=await pool.query(`INSERT INTO usage_daily AS d VALUES(CURRENT_DATE,$1)
 ON CONFLICT(day) DO UPDATE SET units=d.units+EXCLUDED.units
 WHERE d.units+EXCLUDED.units<=200 RETURNING units`,[cost])
 return result.rowCount===1
}

import {limits,premium} from './premium.mjs'
let schema
async function usageTable(){
  if(!schema)schema=pool.query(`CREATE TABLE IF NOT EXISTS skill_usage (
    account text, period text, action text, used integer NOT NULL,
    PRIMARY KEY(account,period,action))`).catch(e=>{schema=null;throw e})
  await schema
}
export async function eraseUsage(id){
  if(!id)return
  await usageTable()
  await pool.query('DELETE FROM skill_usage WHERE account=$1',[id])
}
export async function claim(id,action,reviewer=false,allowSandbox=false){
  if(!id)return async()=>{}
  await usageTable()
  const period=new Date().toISOString().slice(0,7)
  const args=[id,period,action]
  const take=async cap=>(await pool.query(`INSERT INTO skill_usage AS u VALUES($1,$2,$3,1)
    ON CONFLICT(account,period,action) DO UPDATE SET used=u.used+1
    WHERE u.used<$4 RETURNING used`,[...args,cap])).rowCount===1
  if(!await take(limits.free[action])){
    if((!reviewer && !await premium(id,allowSandbox)) || !await take(limits.premium[action]))return null
  }
  return ()=>pool.query('UPDATE skill_usage SET used=used-1 WHERE account=$1 AND period=$2 AND action=$3 AND used>0',args)
}
