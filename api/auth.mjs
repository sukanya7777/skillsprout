import {emailKey} from './reports.mjs'
import {OAuth2Client} from 'google-auth-library'
const google = new OAuth2Client()
export async function authenticate(header, audience=process.env.GOOGLE_WEB_CLIENT_ID, verifier=google) {
  const match = /^Bearer ([^\s]+)$/.exec(header || '')
  if (!audience || !match) throw Error('Missing credentials')
  const ticket = await verifier.verifyIdToken({idToken:match[1],audience})
  const data = ticket.getPayload()
  if (!data?.sub || data.aud !== audience || !Number.isSafeInteger(data.exp) ||
      data.exp <= Date.now()/1000) throw Error('Invalid credentials')
  return {sub:data.sub,exp:data.exp,emailKey:data.email_verified&&data.email?emailKey(data.email):undefined}
}
