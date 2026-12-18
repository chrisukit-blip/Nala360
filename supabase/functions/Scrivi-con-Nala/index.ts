Deno.serve(async (req) => {
 const cors={"Access-Control-Allow-Origin":"https://chrisukit-blip.github.io","Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"};
 const json=(data:unknown,status=200)=>Response.json(data,{status,headers:cors});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers:cors});
 if(req.method!=="POST")return json({error:"Metodo non consentito"},405);
 try{
 const authorization=req.headers.get("Authorization");
 if(!authorization?.startsWith("Bearer "))return json({error:"Accesso non autorizzato"},401);
 const base=Deno.env.get("SUPABASE_URL"),anon=Deno.env.get("SUPABASE_ANON_KEY"),apiKey=Deno.env.get("OPENAI_API_KEY");
 const headers={Authorization:authorization,apikey:anon!,"Content-Type":"application/json"};
 const user=await fetch(base+"/auth/v1/user",{headers});
 if(!user.ok)return json({error:"Sessione non valida"},401);
 const {prompt}=await req.json();
 if(typeof prompt!=="string"||!prompt.trim()||prompt.length>4000)return json({error:"Richiesta non valida"},400);
 if(!apiKey)return json({error:"Assistente non configurato"},503);
 const quota=await fetch(base+"/rest/v1/rpc/consume_nala_ai_quota",{method:"POST",headers,body:"{}"});
 if(!quota.ok)return json({error:"Controllo disponibilità non riuscito"},503);
 const allowed=await quota.json();
 if(allowed==="denied")return json({error:"Assistente non abilitato per questo account"},403);
 if(allowed==="limit")return json({error:"Limite mensile di Nala raggiunto"},429);
 if(allowed!=="ok")return json({error:"Controllo disponibilità non riuscito"},503);
 const response=await fetch("https://api.openai.com/v1/responses",{method:"POST",headers:{Authorization:"Bearer "+apiKey,"Content-Type":"application/json"},body:JSON.stringify({model:"gpt-4.1-mini",instructions:"Sei Nala 360, assistente per artigiani italiani. Aiuta a scrivere descrizioni e lavorazioni professionali e a porre domande mirate. Non inventare prezzi, quantità, misure, scadenze, aliquote IVA o dati fiscali. Non affermare di aver salvato, inviato o emesso documenti. Le proposte vanno riviste dal professionista. Rispondi in italiano.",input:prompt,max_output_tokens:1000,store:false})});
 if(!response.ok)return json({error:"Servizio AI non disponibile",status:response.status},502);
 const data=await response.json();
 const testo=(data.output??[]).flatMap((i:any)=>i.content??[]).filter((i:any)=>i.type==="output_text").map((i:any)=>i.text).join("\n");
 if(!testo.trim())return json({error:"Nessuna risposta disponibile"},502);
 return json({success:true,risposta:testo});
 }catch{return json({error:"Errore della funzione"},500)}
});