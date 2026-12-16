const BASE='https://fitclub-api-9nnt.onrender.com/api/v1';
const r0 = await fetch(BASE+'/auth/login',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email:'demo.client1@fitclub-demo.test',password:'Demo!2026'})});
const tok=(await r0.json()).data.access_token;
const get = async (p,opts={}) => { const r = await fetch(BASE+p,{...opts,headers:{'content-type':'application/json',authorization:'Bearer '+tok}}); return [r.status, await r.text()]; };
console.log('GET  ', ...(await get('/client/water')).map((v,i)=>i? v.slice(0,140):v));
console.log('PUT 2', ...(await get('/client/water',{method:'PUT',body:JSON.stringify({cups:2})})).map((v,i)=>i? v.slice(0,140):v));
console.log('GET  ', ...(await get('/client/water')).map((v,i)=>i? v.slice(0,140):v));
console.log('PUT bad', (await get('/client/water',{method:'PUT',body:JSON.stringify({cups:'x'})}))[0]);
