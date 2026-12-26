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
 const cost=action==='course'?5:action==='listen'?2:3
 const result=await pool.query(`INSERT INTO usage_daily AS d VALUES(CURRENT_DATE,$1)
 ON CONFLICT(day) DO UPDATE SET units=d.units+EXCLUDED.units
 WHERE d.units+EXCLUDED.units<=200 RETURNING units`,[cost])
 return result.rowCount===1
}
