import {readFileSync,writeFileSync,existsSync,mkdirSync} from 'node:fs';
import {randomBytes} from 'node:crypto';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import assert from 'node:assert/strict';
process.chdir(fileURLToPath(new URL('..',import.meta.url)));
const base=(process.env.DEMO_BASE_URL||'http://localhost:8088').replace(/\/$/,'');
const target=new URL(base);
if(target.protocol!=='http:'||!['localhost','127.0.0.1'].includes(target.hostname)||target.username||target.password||target.pathname!=='/'||target.search||target.hash)throw Error('Demo fixtures require a local loopback HTTP gateway');
const file='.local/demo-credentials.json';mkdirSync('.local',{recursive:true});
const accounts=existsSync(file)?JSON.parse(readFileSync(file,'utf8')):{};
const definitions={
 customer:{email:'customer@waweigg.test',role:'CUSTOMER'},
 restaurant:{email:'restaurant@waweigg.test',role:'RESTAURANT'},
 delivery:{email:'delivery@waweigg.test',role:'DRIVER'},
 admin:{email:'admin@waweigg.test',role:'ADMIN'},
 restaurantCoconut:{email:'coconut@waweigg.test',role:'RESTAURANT'},
 restaurantChaya:{email:'chaya@waweigg.test',role:'RESTAURANT'},
};
const accountsOnly=process.argv.includes('--restaurant-accounts-only');
const roles=Object.keys(definitions).filter(role=>!accountsOnly||definitions[role].role==='RESTAURANT');
if(accountsOnly&&!['customer','restaurant','delivery','admin'].every(role=>accounts[role]?.id))throw Error('Run normal local demo setup before upgrading restaurant accounts');
const save=()=>writeFileSync(file,JSON.stringify(accounts,null,2)+'\n');
async function authenticate(path,body){
 for(let attempt=0;attempt<3;attempt++){
  const response=await fetch(base+path,{method:'POST',headers:{'content-type':'application/json',Origin:base},body:JSON.stringify(body),signal:AbortSignal.timeout(15000)});
  if(response.status!==429)return response;
  const seconds=Math.min(60,Math.max(1,Math.ceil(Number(response.headers.get('retry-after'))||60)));
  await response.arrayBuffer();
  console.log('Waiting for the local authentication rate limit.');
  await new Promise(resolve=>setTimeout(resolve,seconds*1000));
 }
 throw Error('Local authentication is still rate limited; retry setup shortly');
}
for(const role of roles){
 if(!accounts[role]){
  const email=definitions[role].email,password='Wg-'+randomBytes(12).toString('base64url');
  const r=await authenticate('/api/auth/sign-up/email',{email,password,name:'waweigg Demo '+role});
  if(!r.ok)throw Error('Could not create '+role+' fixture. Existing accounts are never reset automatically.');
  accounts[role]={email,password,id:(await r.json()).user.id};save();
 }
 if(accounts[role].email!==definitions[role].email||typeof accounts[role].id!=='string')throw Error('Invalid local account fixture: '+role);
}
const restaurants=[
 {id:'mlp-demo-malabar',owner:'restaurant',name:'Malabar Biriyani House (Demo)',latitude:11.0735,longitude:76.0740,menu:[['Chicken dum biriyani','Fragrant rice, chicken and Malabar spices.',18000],['Vegetable biriyani','Seasonal vegetables with fragrant rice.',14000],['Lime soda','Fresh lime with a sparkling finish.',4500]]},
 {id:'mlp-demo-coconut',owner:'restaurantCoconut',name:'Coconut & Curry (Demo)',latitude:11.0750,longitude:76.0750,menu:[['Kerala meals','Rice, vegetable sides, sambar and papadam.',12000],['Porotta with chicken curry','Two flaky porottas with a coconut-based curry.',16000],['Fish curry meals','Rice, fish curry and vegetable sides.',19000]]},
 {id:'mlp-demo-chaya',owner:'restaurantChaya',name:'Chaya Corner (Demo)',latitude:11.0720,longitude:76.0730,menu:[['Chaya and pazham pori','Milk tea with two banana fritters.',6000],['Appam and vegetable stew','Two appams with gently spiced coconut stew.',10000],['Sulaimani','Black tea with lime and spices.',2500]]},
];
const context={accounts:Object.fromEntries(roles.map(r=>[r,{id:accounts[r].id,email:accounts[r].email,role:definitions[r].role}])),restaurants,accountsOnly};
function run(service,source){execFileSync('docker',['compose','-f','compose.yaml','-f','compose.services.yaml','exec','-T','-e','DEMO_FIXTURE='+JSON.stringify(context),service,'node','--input-type=module'],{input:source,stdio:['pipe','pipe','pipe']});}
run('identity',`
import {Database} from './dist/database.js';
if(process.env.APP_ENV!=='development')throw Error('Development only');
const {accounts,restaurants,accountsOnly}=JSON.parse(process.env.DEMO_FIXTURE),db=new Database();await db.ready();
await db.$transaction(async tx=>{
 for(const r of restaurants){
  if(accountsOnly){if(!await tx.restaurant.findUnique({where:{id:r.id}}))throw Error('Existing sample restaurant required');}
  else await tx.restaurant.upsert({where:{id:r.id},create:{id:r.id,name:r.name},update:{name:r.name}});
 }
 for(const [label,a] of Object.entries(accounts)){
  const role=a.role;
  const u=await tx.user.findUnique({where:{id:a.id}});
  if(!u||u.email!==a.email||!a.email.endsWith('@waweigg.test')||u.disabled||!['CUSTOMER',role].includes(u.role))throw Error('Invalid local fixture');
  if(role==='DRIVER')await tx.driverProfile.upsert({where:{userId:a.id},create:{userId:a.id,approved:true},update:{approved:true}});
  if(u.role!==role){await tx.user.update({where:{id:a.id},data:{role}});await tx.session.deleteMany({where:{userId:a.id}});await tx.auditEvent.create({data:{actorId:'local-demo-operator',targetId:a.id,action:'LOCAL_DEMO_'+role}});}
 }
 const owners=restaurants.map(r=>accounts[r.owner].id);
 for(const r of restaurants){
  const userId=accounts[r.owner].id;
  await tx.restaurantMembership.deleteMany({where:{restaurantId:r.id,userId:{in:owners.filter(id=>id!==userId)}}});
  await tx.restaurantMembership.upsert({where:{userId_restaurantId:{userId,restaurantId:r.id}},create:{userId,restaurantId:r.id},update:{}});
  await tx.auditEvent.create({data:{actorId:'local-demo-operator',targetId:userId,action:'LOCAL_DEMO_RESTAURANT_OWNERSHIP'}});
 }
 await tx.session.deleteMany({where:{userId:{in:owners}}});
});await db.$disconnect();`);
run('restaurants',`
import {Database} from './dist/database.js';
if(process.env.APP_ENV!=='development')throw Error('Development only');
const {accounts,restaurants,accountsOnly}=JSON.parse(process.env.DEMO_FIXTURE),db=new Database();await db.ready();
await db.$transaction(async tx=>{
 for(const [index,r] of restaurants.entries()){
  const userId=accounts[r.owner].id,owners=restaurants.map(other=>accounts[other.owner].id);
  if(accountsOnly){
   if(!await tx.restaurant.findUnique({where:{id:r.id}}))throw Error('Existing sample restaurant required');
  }else{
  const data={name:r.name,address:'Sample pickup, Malappuram, Kerala — fictional test restaurant',latitude:r.latitude,longitude:r.longitude,timezone:'Asia/Kolkata',hours:Array.from({length:7},(_,day)=>({day,open:0,close:1440})),status:'APPROVED',active:true};
  const row=await tx.restaurant.upsert({where:{id:r.id},create:{id:r.id,...data,createdAt:new Date(Date.now()-index*1000)},update:{...data,menuVersion:{increment:1},version:{increment:1}}});
  await tx.approvalEvent.create({data:{restaurantId:r.id,actorId:'local-demo-operator',action:'APPROVED',reason:'User-authorized fictional Malappuram demo',version:row.version}});
  }
  await tx.restaurantMember.deleteMany({where:{restaurantId:r.id,userId:{in:owners.filter(id=>id!==userId)}}});
  await tx.restaurantMember.upsert({where:{restaurantId_userId:{restaurantId:r.id,userId}},create:{restaurantId:r.id,userId},update:{}});
  if(accountsOnly)continue;
  const categoryId=r.id+'-popular';await tx.menuCategory.upsert({where:{id:categoryId},create:{id:categoryId,restaurantId:r.id,name:'Popular picks',position:0},update:{archivedAt:null}});
  for(const [i,item] of r.menu.entries()){
   const data={restaurantId:r.id,categoryId,name:item[0],description:item[1]+' Sample menu and test price.',priceMinor:item[2],currency:'INR',available:true,archivedAt:null};
   await tx.menuItem.upsert({where:{id:r.id+'-item-'+i},create:{id:r.id+'-item-'+i,...data},update:data});
  }
 }
 if(!accountsOnly)await tx.restaurant.updateMany({where:{id:'day5-demo-kitchen'},data:{name:'waweigg Test Kitchen (demo)'}});
});await db.$disconnect();`);
if(!accountsOnly)run('drivers',`
import pg from 'pg';if(process.env.APP_ENV!=='development')throw Error('Development only');
const {accounts}=JSON.parse(process.env.DEMO_FIXTURE),c=new pg.Client({connectionString:process.env.DRIVERS_DATABASE_URL});await c.connect();await c.query('BEGIN');
await c.query("INSERT INTO driver_profiles(user_id,name,vehicle,status) VALUES($1,'waweigg Demo Driver','DEMO-TAXI','APPROVED') ON CONFLICT(user_id) DO UPDATE SET status='APPROVED',online=false,version=driver_profiles.version+1",[accounts.delivery.id]);
await c.query("INSERT INTO driver_audit(actor,driver_id,action) VALUES('local-demo-operator',$1,'APPROVED')",[accounts.delivery.id]);await c.query('COMMIT');await c.end();`);
for(const role of roles){
 const a=accounts[role],r=await authenticate('/api/auth/sign-in/email',{email:a.email,password:a.password});
 if(!r.ok)throw Error(role+' login failed');
 const token=r.headers.get('set-auth-token');assert.ok(token,'Expected authenticated session');
 const request=path=>fetch(base+path,{headers:{authorization:'Bearer '+token},signal:AbortSignal.timeout(15000)});
 try{
  const me=await request('/me');assert.equal(me.status,200);assert.equal((await me.json()).role,definitions[role].role);
  const owned=restaurants.find(restaurant=>restaurant.owner===role);
  if(owned){
   for(const path of ['/restaurant-onboarding/mine','/dashboard']){
    const response=await request(path);assert.equal(response.status,200);
    const data=await response.json(),rows=path==='/dashboard'?data.restaurants:data;
    assert.deepEqual(rows.filter(row=>restaurants.some(sample=>sample.id===row.id)).map(row=>row.id),[owned.id],'Expected only the assigned sample restaurant');
   }
   for(const restaurant of restaurants){
    for(const path of ['/restaurants/'+restaurant.id+'/private','/restaurant-onboarding/'+restaurant.id,'/restaurant-onboarding/'+restaurant.id+'/menu','/orders/kitchen/'+restaurant.id]){
     const response=await request(path);await response.arrayBuffer();
     assert.equal(response.status,restaurant.id===owned.id?200:404,'Restaurant account isolation: '+path);
    }
   }
   console.log('Verified separate restaurant access: '+a.email+' → '+owned.name);
  }
 }finally{
  const logout=await fetch(base+'/api/auth/sign-out',{method:'POST',headers:{'content-type':'application/json',Origin:base,authorization:'Bearer '+token},body:'{}',signal:AbortSignal.timeout(15000)});
  assert.ok(logout.ok,'Could not close demo verification session');await logout.arrayBuffer();
 }
}
accounts.restaurantAccountsVersion=1;save();
console.log('Verified local demo accounts with a separate owner for each sample restaurant. Credentials: .local/demo-credentials.json');
