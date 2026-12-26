// Lambda Function URL v2. No text, keys or raw addresses in application logs.
const {createHash} = require('node:crypto')
exports.handle = async (event, reserve, getKey, call) => {
  const reply = (statusCode, data = {}) => ({
    statusCode, headers:{'content-type':'application/json','cache-control':'no-store'},
    body:JSON.stringify(data)
  })
  const http = event.requestContext?.http
  const headers = event.headers || {}
  if (headers.origin && headers.origin !== 'https://sukanya7777.github.io') return reply(403)
  if (http?.method !== 'POST' || !http.sourceIp || event.isBase64Encoded ||
      headers['content-type']?.split(';')[0] !== 'application/json' ||
      !/^\/api\/(course|feedback|tutor|listen)$/.test(event.rawPath) ||
      !event.body || event.body.length > 6000) return reply(400)
  const action = event.rawPath.slice(5)
  let input
  try { input = JSON.parse(event.body) } catch { return reply(400) }
  if (!input || typeof input.text !== 'string' || !input.text.trim() ||
      input.text.length > (action === 'course' ? 300 : 1800) ||
      typeof input.lang !== 'string' || !Object.hasOwn(languages,input.lang)) return reply(400)
  try {
    const key = await getKey()
    if(!key) return reply(503)
    const day = new Date().toISOString().slice(0,10)
    const id = createHash('sha256').update(key+day+http.sourceIp).digest('hex')
    await reserve(day, id, action === 'course' ? 5 : 1)
    process.env.SARVAM_API_KEY = key
    return reply(200, await call(action,input))
  } catch(e) {
    return reply(e.name === 'TransactionCanceledException' ? 429 : 503)
  }
}
exports.handler = async event => {
  const {SSMClient,GetParameterCommand}=require('@aws-sdk/client-ssm')
  const {DynamoDBClient,TransactWriteItemsCommand}=require('@aws-sdk/client-dynamodb')
  const getKey=async()=> (await new SSMClient({}).send(new GetParameterCommand({
    Name:'/skillsprout/sarvam',WithDecryption:true
  }))).Parameter.Value
  const reserve=(day,id,weight)=>new DynamoDBClient({}).send(new TransactWriteItemsCommand({
    TransactItems:[[day,200],[id,30]].map(([pk,max])=>({Update:{
      TableName:process.env.QUOTA_TABLE,Key:{pk:{S:pk}},
      UpdateExpression:'SET expiresAt = :expiry ADD usedUnits :weight',
      ConditionExpression:'attribute_not_exists(usedUnits) OR usedUnits <= :remaining',
      ExpressionAttributeValues:{
        ':expiry':{N:String(Math.floor(Date.now()/1000)+172800)},
        ':weight':{N:String(weight)},':remaining':{N:String(max-weight)}
      }
    }}))
  }))
  return exports.handle(event,reserve,getKey,service)
}
