export default {
 async fetch(request, env) {
  const url = new URL(request.url);
  if (url.pathname === "/") return Response.json({name:"Piriquito AI",version:"3.6",status:"online",githubConfigured:!!env.PIRIQUITO_TOKEN,offerwallConfigured:!!(env.OFFERWALL_SECRET && env.OFFERWALL_PUBLIC_KEY && env.OFFERWALL_BEARER_TOKEN),rewardsMode:"test"});
  if (url.pathname === "/rewards/challenge" && request.method === "GET") {
   if (!env.TURNSTILE_SITE_KEY || !/^[a-zA-Z0-9_-]+$/.test(env.TURNSTILE_SITE_KEY)) return new Response("Verification unavailable",{status:503});
   return new Response(`<!doctype html><html lang="pt-BR"><meta name="viewport" content="width=device-width,initial-scale=1"><meta charset="utf-8"><title>Piriquito Rewards</title><body><p id="status">Verificando segurança…</p><div class="cf-turnstile" data-sitekey="${env.TURNSTILE_SITE_KEY}" data-action="rewards" data-callback="verified" data-error-callback="failed"></div><script>function verified(token){if(window.webkit?.messageHandlers?.rewardChallenge){window.webkit.messageHandlers.rewardChallenge.postMessage(token);document.getElementById('status').textContent='Conectando…';}else{document.getElementById('status').textContent='Abra pelo aplicativo.';}}function failed(){document.getElementById('status').textContent='Verificação indisponível. Tente novamente.';}</script><script src="https://challenges.cloudflare.com/turnstile/v0/api.js" async defer></script></body></html>`,{headers:{"Content-Type":"text/html; charset=utf-8","Cache-Control":"no-store"}});
  }
  if (url.pathname === "/antifraud/config" && request.method === "GET") {
   if (!env.TURNSTILE_SITE_KEY || !env.TURNSTILE_SECRET_KEY) return Response.json({configured:false},{status:503});
   return Response.json({configured:true,siteKey:env.TURNSTILE_SITE_KEY},{headers:{"Cache-Control":"no-store"}});
  }
  if (url.pathname === "/antifraud/verify" && request.method === "POST") {
   if (!env.TURNSTILE_SECRET_KEY) return Response.json({verified:false},{status:503});
   try {
    const raw=await request.text();
    if(raw.length>8192) return Response.json({verified:false},{status:413});
    const {token}=JSON.parse(raw);
    if(typeof token!=="string" || !token.length || token.length>2048) return Response.json({verified:false},{status:400});
    const form=new URLSearchParams({secret:env.TURNSTILE_SECRET_KEY,response:token});
    const ip=request.headers.get("CF-Connecting-IP");
    if(ip) form.set("remoteip",ip);
    const response=await fetch("https://challenges.cloudflare.com/turnstile/v0/siteverify",{method:"POST",body:form});
    const result=await response.json();
    const verified=response.ok && result.success===true && result.hostname==="piriquito-ai.professorakarinygeo.workers.dev" && result.action==="rewards";
    return Response.json({verified},{status:verified?200:403,headers:{"Cache-Control":"no-store"}});
   } catch {return Response.json({verified:false},{status:400});}
  }
  if (url.pathname === "/rewards/balance" && request.method === "GET") {
   try {
    const auth=request.headers.get("Authorization")||"";
    if(!auth.startsWith("Bearer ") || !env.FIREBASE_WEB_API_KEY || !env.REWARDS_DB) return new Response("Unavailable",{status:503});
    const lookup=await fetch("https://identitytoolkit.googleapis.com/v1/accounts:lookup?key="+encodeURIComponent(env.FIREBASE_WEB_API_KEY),{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({idToken:auth.slice(7)})});
    const account=(await lookup.json()).users?.[0];
    if(!lookup.ok || !account?.emailVerified || !account.localId || account.disabled) return new Response("Unauthorized",{status:401});
    await env.REWARDS_DB.prepare("CREATE TABLE IF NOT EXISTS reward_events (transaction_id TEXT NOT NULL,event_status TEXT NOT NULL CHECK(event_status IN ('1','2')),user_id TEXT NOT NULL,reward_decimal TEXT NOT NULL,received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,PRIMARY KEY(transaction_id,event_status))").run();
    const rows=await env.REWARDS_DB.prepare("SELECT reward_decimal FROM reward_events e WHERE user_id=? AND event_status='1' AND NOT EXISTS (SELECT 1 FROM reward_events r WHERE r.transaction_id=e.transaction_id AND r.event_status='2')").bind(account.localId).all();
    let total=0n;
    for(const row of rows.results){const [a,b=""]=row.reward_decimal.split(".");total+=BigInt(a)*100000000n+BigInt(b.padEnd(8,"0"));}
    return Response.json({balance:String(total/100000000n)+"."+String(total%100000000n).padStart(8,"0"),unit:"virtual",cashEnabled:false},{headers:{"Cache-Control":"no-store"}});
   } catch {return new Response("Unavailable",{status:503});}
  }
  if (url.pathname === "/rewards/ads" && request.method === "POST") {
   if(!env.OFFERWALL_PUBLIC_KEY || !env.OFFERWALL_SECRET || !env.TURNSTILE_SECRET_KEY) return Response.json({error:"Not configured"},{status:503});
   try {
    const auth=request.headers.get("Authorization")||"";
    if(!auth.startsWith("Bearer ") || auth.length>8192) return new Response("Unauthorized",{status:401});
    if(!env.FIREBASE_WEB_API_KEY) return new Response("Firebase not configured",{status:503});
    const lookup=await fetch("https://identitytoolkit.googleapis.com/v1/accounts:lookup?key="+encodeURIComponent(env.FIREBASE_WEB_API_KEY),{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({idToken:auth.slice(7)})});
    const account=(await lookup.json()).users?.[0];
    if(!lookup.ok || !account?.emailVerified || !account.localId || account.disabled) return new Response("Unauthorized",{status:401});
    const raw=await request.text();
    if(raw.length>8192) return new Response("Too large",{status:413});
    const {token}=JSON.parse(raw);
    if(typeof token!=="string" || !token.length || token.length>2048) return new Response("Invalid challenge",{status:400});
    const verification=await fetch("https://challenges.cloudflare.com/turnstile/v0/siteverify",{method:"POST",body:new URLSearchParams({secret:env.TURNSTILE_SECRET_KEY,response:token})});
    const check=await verification.json();
    if(!verification.ok || !check.success || check.hostname!=="piriquito-ai.professorakarinygeo.workers.dev" || check.action!=="rewards") return new Response("Forbidden",{status:403});
    const id=account.localId, expires=String(Math.floor(Date.now()/1000)+3600), encoder=new TextEncoder();
    const key=await crypto.subtle.importKey("raw",encoder.encode(env.OFFERWALL_SECRET),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
    const bytes=await crypto.subtle.sign("HMAC",key,encoder.encode(["offerwall-user-v1",env.OFFERWALL_PUBLIC_KEY,id,expires].join("\n")));
    const signature=Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,"0")).join("");
    const link=new URL("https://offerwall.me/offerwall/"+encodeURIComponent(env.OFFERWALL_PUBLIC_KEY)+"/"+encodeURIComponent(id));
    link.searchParams.set("identityExpires",expires);
    link.searchParams.set("identitySignature",signature);
    return Response.json({url:link.href,cashEnabled:false},{headers:{"Cache-Control":"no-store"}});
   } catch {return new Response("Request failed",{status:400});}
  }
  if (url.pathname === "/rewards/test-link") {
   if(request.method !== "POST") return new Response("Method not allowed",{status:405});
   if(!env.BUILD_ACCESS_KEY || request.headers.get("Authorization") !== `Bearer ${env.BUILD_ACCESS_KEY}`) return new Response("Unauthorized",{status:401});
   if(!env.OFFERWALL_PUBLIC_KEY || !env.OFFERWALL_SECRET) return new Response("Not configured",{status:503});
   const id="test-user-123", expires=String(Math.floor(Date.now()/1000)+3600);
   const encoder=new TextEncoder();
   const key=await crypto.subtle.importKey("raw",encoder.encode(env.OFFERWALL_SECRET),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
   const bytes=await crypto.subtle.sign("HMAC",key,encoder.encode(["offerwall-user-v1",env.OFFERWALL_PUBLIC_KEY,id,expires].join("\n")));
   const signature=Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,"0")).join("");
   const link=new URL("https://offerwall.me/offerwall/"+encodeURIComponent(env.OFFERWALL_PUBLIC_KEY)+"/"+id);
   link.searchParams.set("identityExpires",expires);
   link.searchParams.set("identitySignature",signature);
   return Response.json({url:link.href,mode:"private-test",cashEnabled:false},{headers:{"Cache-Control":"no-store"}});
  }
  if (url.pathname === "/offerwall/postback") {
   if(request.method !== "POST") return new Response("Method not allowed",{status:405});
   if(!env.OFFERWALL_SECRET) return new Response("Not configured",{status:503});
   if(!["95.216.65.163","2a01:4f9:2b:1dc::2"].includes(request.headers.get("CF-Connecting-IP"))) return new Response("Forbidden",{status:403});
   try {
    const raw=await request.text();
    if(raw.length>16000) return new Response("Too large",{status:413});
    const p=new URLSearchParams(url.search);
    for (const key of new Set(p.keys())) {
      if (p.getAll(key).length !== 1) return new Response("Duplicate parameter",{status:400});
    }
    const body=request.headers.get("content-type")?.includes("application/json") ? Object.entries(JSON.parse(raw)) : new URLSearchParams(raw);
    for(const [k,v] of body) {if(p.has(k)) return new Response("Duplicate parameter",{status:400}); p.set(k,String(v));}
    const user=p.get("subId"), tx=p.get("transId"), reward=p.get("reward"), sig=p.get("signature"), status=p.get("status");
    if(!user || user.length>128 || !tx || tx.length>256 || !reward || !/^-?\d{1,12}(\.\d{1,8})?$/.test(reward) || !/^[a-fA-F0-9]{32}$/.test(sig||"") || !["1","2"].includes(status)) return new Response("Invalid parameters",{status:400});
    const hash=await crypto.subtle.digest("MD5",new TextEncoder().encode(user+tx+reward+env.OFFERWALL_SECRET));
    const expected=Array.from(new Uint8Array(hash),b=>b.toString(16).padStart(2,"0")).join("");
    let diff=0; for(let i=0;i<32;i++) diff|=expected.charCodeAt(i)^sig.toLowerCase().charCodeAt(i);
    if(diff) return new Response("Invalid signature",{status:403});
    if(p.get("debug")==="1" && tx.startsWith("TEST-") && user==="test-user-123") return new Response("ok",{status:200});
    if(p.get("debug")==="1" || tx.startsWith("TEST-") || user==="test-user-123") return new Response("Invalid test",{status:400});
    if(!env.REWARDS_DB) return new Response("Database unavailable",{status:503});
    await env.REWARDS_DB.prepare("CREATE TABLE IF NOT EXISTS reward_events (transaction_id TEXT NOT NULL,event_status TEXT NOT NULL CHECK(event_status IN ('1','2')),user_id TEXT NOT NULL,reward_decimal TEXT NOT NULL,received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,PRIMARY KEY(transaction_id,event_status))").run();
    await env.REWARDS_DB.prepare("INSERT INTO reward_events(transaction_id,event_status,user_id,reward_decimal) VALUES(?,?,?,?) ON CONFLICT(transaction_id,event_status) DO NOTHING").bind(tx,status,user,reward.replace(/^-/,"")).run();
    return new Response("ok");
   } catch {return new Response("Invalid callback",{status:400});}
  }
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