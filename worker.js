export default {
 async fetch(request, env) {
  const url = new URL(request.url);
  if (url.pathname === "/") return Response.json({name:"Piriquito AI",version:"3.5",status:"online",githubConfigured:!!env.PIRIQUITO_TOKEN,offerwallConfigured:!!(env.OFFERWALL_SECRET && env.OFFERWALL_PUBLIC_KEY && env.OFFERWALL_BEARER_TOKEN),rewardsMode:"test"});
  if (url.pathname === "/offerwall/postback") return Response.json({service:"Piriquito Rewards",mode:"test",credited:false,message:"Reward processing disabled"}, {status:503});
  if (url.pathname !== "/create-app" || request.method !== "POST") return new Response("Not found",{status:404});
  if (!env.BUILD_ACCESS_KEY || request.headers.get("Authorization") !== `Bearer ${env.BUILD_ACCESS_KEY}`) return new Response("Unauthorized",{status:401});
  try {
   const data=await request.json(); const inputs={};
   for(const key of ["app_name","theme","features","screens","appearance","colors","accounts","logo_base64"]) inputs[key]=String(data[key]||"");
   if(!inputs.app_name || JSON.stringify(inputs).length>60000) return new Response("Invalid inputs",{status:400});
   const result=await fetch("https://api.github.com/repos/professorakarinygeo-cloud/Piriquito-AI/actions/workflows/create-illustrated-app.yml/dispatches",{method:"POST",headers:{"Authorization":`Bearer ${env.PIRIQUITO_TOKEN}`,"Accept":"application/vnd.github+json","User-Agent":"Piriquito-AI","Content-Type":"application/json"},body:JSON.stringify({ref:"main",inputs})});
   return Response.json({success:result.ok,status:result.status},{status:result.ok?202:502});
  } catch {return Response.json({success:false},{status:400});}
 }
};