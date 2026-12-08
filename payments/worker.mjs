// Test-only checkout; deploy separately with a test LNbits instance.
const catalog = {"kiwi-wallpaper": {amount:1,memo:"Piriquito Store - Wallpaper Kiwi"}};
export default {async fetch(request,env) {
 const reply=(body,status=200)=>Response.json(body,{status,headers:{"Cache-Control":"no-store"}});
 if(env.PAYMENTS_TEST_ONLY!=="true" || !env.LNBITS_TEST_URL || !env.LNBITS_INVOICE_KEY) return reply({error:"Test checkout not configured"},503);
 const url=new URL(request.url);
 const base=new URL(env.LNBITS_TEST_URL);
 if(base.protocol!=="https:") return reply({error:"HTTPS required"},503);
 const headers={"X-Api-Key":env.LNBITS_INVOICE_KEY,"Content-Type":"application/json"};
 try {
 if(request.method==="POST" && url.pathname==="/test/checkout"){
 const {product}=await request.json();
 if(!Object.hasOwn(catalog,product)) return reply({error:"Unknown product"},400);
 const item=catalog[product];
 const res=await fetch(new URL("/api/v1/payments",base),{method:"POST",headers,body:JSON.stringify({out:false,amount:item.amount,unit:"sat",memo:item.memo,expiry:600})});
 if(!res.ok) return reply({error:"Invoice unavailable"},502);
 const data=await res.json();
 return reply({test:true,invoice:data.payment_request,paymentHash:data.payment_hash,checkingId:data.checking_id});
 }
 if(request.method==="GET" && url.pathname.startsWith("/test/status/")){
 const id=url.pathname.split("/").pop();
 if(!/^[a-zA-Z0-9_-]{16,128}$/.test(id)) return reply({error:"Invalid ID"},400);
 const res=await fetch(new URL("/api/v1/payments/"+encodeURIComponent(id),base),{headers});
 if(!res.ok) return reply({error:"Status unavailable"},502);
 const data=await res.json();
 return reply({test:true,paid:data.paid===true});
 }
 return reply({error:"Not found"},404);
 } catch {return reply({error:"Checkout unavailable"},502);}
}};