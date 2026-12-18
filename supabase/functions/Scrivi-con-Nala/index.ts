
Deno.serve(async (req) => {
  const cors = {"Access-Control-Allow-Origin":"https://chrisukit-blip.github.io","Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"};
  if (req.method === "OPTIONS") return new Response(null,{status:204,headers:cors});
  if (req.method !== "POST") return Response.json({error:"Metodo non consentito"},{status:405,headers:cors});
  const json = (data: unknown, status = 200) =>
    Response.json(data, { status, headers:cors });

  const authorization = req.headers.get("Authorization");

if (!authorization?.startsWith("Bearer ")) {
  return json({ error: "Accesso non autorizzato" }, 401);
}

const verifica = await fetch(
  `${Deno.env.get("SUPABASE_URL")}/auth/v1/user`,
  {
    headers: {
      Authorization: authorization,
      apikey: Deno.env.get("SUPABASE_ANON_KEY")!
    }
  }
);

if (!verifica.ok) {
  return json({ error: "Sessione non valida" }, 401);
}

const utente = await verifica.json();

if (utente.id !== "5a72fdbc-2f48-45e5-9e00-2b00ad0c83e4") {
  return json({ error: "Utente non autorizzato" }, 403);
}

  try {
    const { prompt } = await req.json();

    if (typeof prompt !== "string" || !prompt.trim() || prompt.length > 6000) {
      return json({ error: "Richiesta non valida" }, 400);
    }

    const apiKey = Deno.env.get("OPENAI_API_KEY");

    if (!apiKey) {
      return json({ error: "Chiave OpenAI mancante" }, 500);
    }

    const response = await fetch(
      "https://api.openai.com/v1/responses",
      {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${apiKey}`,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          model: "gpt-4.1-mini",
          instructions: "Sei Nala 360, un assistente professionale per preventivi aziendali. Aiuta a scrivere descrizioni, lavorazioni, misure, prezzi, sconti, IVA e condizioni di pagamento. Rispondi in italiano. Non inventare prezzi, aliquote IVA, misure o condizioni mancanti. Fai domande mirate se servono dati. Non affermare di aver salvato, inviato o emesso documenti.",
          input: prompt,
          max_output_tokens: 1000,
          store: false
        })
      }
    );

    const data = await response.json();

    if (!response.ok) {
      return json({
        error: "Errore OpenAI",
        status: response.status
      }, 502);
    }

    const testo = (data.output ?? [])
      .flatMap((item: any) => item.content ?? [])
      .filter((item: any) => item.type === "output_text")
      .map((item: any) => item.text)
      .join("\n");

    return json({
      success: true,
      risposta: testo
    });

  } catch {
    return json({ error: "Errore della funzione" }, 500);
  }
});
