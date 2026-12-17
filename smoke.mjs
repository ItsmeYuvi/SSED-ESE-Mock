import { randomUUID } from 'node:crypto'
const base = process.argv[2] || 'http://127.0.0.1'
const user = {name:'Practice',email:randomUUID()+'@example.test',password:randomUUID()}
let token
async function call(path,body,method=body?'POST':'GET'){
  const res=await fetch(base+path,{method,headers:{'Content-Type':'application/json',...(token?{Authorization:'Bearer '+token}:{})},body:JSON.stringify(body)})
  if (!res.ok) throw Error(path+' HTTP '+res.status)
  console.log(method,path,res.status)
  return res.json()
}
console.log(await call('/health'))
await call('/api/auth/register',user)
token=(await call('/api/auth/login',user)).token
const {task}=await call('/api/tasks',{title:'Rehearse deployment'})
for(const expected of ['postgres','redis-cache']){
  const {source,tasks}=await call('/api/tasks')
  if(source!==expected || tasks[0]?.id!==task.id) throw Error('Unexpected task or source')
  console.log(source)
}
await call('/api/tasks/'+task.id,{status:'Completed'},'PATCH')
const result=await call('/api/tasks')
if(result.source!=='postgres'||result.tasks[0].status!=='Completed') throw Error('Stale cache')
console.log('Cache invalidated after edit')
