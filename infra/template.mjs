import {fileURLToPath} from 'node:url'
import {readFileSync} from 'node:fs'
import {Script} from 'node:vm'
const read=p=>readFileSync(new URL(p,import.meta.url),'utf8')
const source=read('../api/server.mjs')
const core=source.slice(source.indexOf('const languages='),source.indexOf('const reports=')).replaceAll('export ','')
export const code=core+'\n'+read('./handler.cjs')
new Script(code)
const ref=Ref=>({Ref})
const attr=(id,name='Arn')=>({'Fn::GetAtt':[id,name]})
const resource=(Type,Properties)=>({Type,Properties})
const allow=(Action,Resource)=>({Effect:'Allow',Action,Resource})
const grant=(Action,condition)=>resource('AWS::Lambda::Permission',{
  Action,Principal:'*',FunctionName:ref('Api'),...condition
})
export const stack={
  Resources:{
    Quotas:resource('AWS::DynamoDB::Table',{
      BillingMode:'PAY_PER_REQUEST',AttributeDefinitions:[{AttributeName:'pk',AttributeType:'S'}],
      KeySchema:[{AttributeName:'pk',KeyType:'HASH'}],
      TimeToLiveSpecification:{AttributeName:'expiresAt',Enabled:true}
    }),
    Role:resource('AWS::IAM::Role',{
      AssumeRolePolicyDocument:{Version:'2012-10-17',Statement:[{
        Effect:'Allow',Principal:{Service:'lambda.amazonaws.com'},Action:'sts:AssumeRole'
      }]},
      Policies:[{PolicyName:'SkillSprout',PolicyDocument:{Version:'2012-10-17',Statement:[
        allow('ssm:GetParameter',{'Fn::Sub':'arn:aws:ssm:${AWS::Region}:${AWS::AccountId}:parameter/skillsprout/sarvam'}),
        allow('dynamodb:UpdateItem',attr('Quotas'))
      ]}}]
    }),
    Api:resource('AWS::Lambda::Function',{
      Runtime:'nodejs22.x',Handler:'index.handler',Timeout:90,MemorySize:256,
      Role:attr('Role'),Code:{ZipFile:code},Environment:{Variables:{QUOTA_TABLE:ref('Quotas')}}
    }),
    Endpoint:resource('AWS::Lambda::Url',{
      TargetFunctionArn:attr('Api'),AuthType:'NONE',
      Cors:{AllowOrigins:['https://sukanya7777.github.io'],AllowMethods:['POST'],AllowHeaders:['content-type']}
    }),
    UrlGrant:grant('lambda:InvokeFunctionUrl',{FunctionUrlAuthType:'NONE'}),
    InvokeGrant:grant('lambda:InvokeFunction',{InvokedViaFunctionUrl:true})
  },
  Outputs:{Origin:{Value:attr('Endpoint','FunctionUrl')}}
}
if(process.argv[1]===fileURLToPath(import.meta.url)) throw Error('Legacy anonymous deployment disabled. Use the Google-protected EC2 service.')
