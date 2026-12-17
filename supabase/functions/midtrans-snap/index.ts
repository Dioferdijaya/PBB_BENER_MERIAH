// @ts-nocheck
// Supabase Edge Function: Midtrans Sandbox Snap Transaction Creator
// Deploy via Supabase Dashboard -> Edge Functions -> Create Function: "midtrans-snap"
// Set Secret di Supabase Dashboard -> Edge Functions -> Secrets: MIDTRANS_SERVER_KEY = SB-Mid-server-xxxx

Deno.serve(async (req: Request) => {
  const corsHeaders = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  };

  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY");
    if (!serverKey) {
      return new Response(
        JSON.stringify({
          error: "MIDTRANS_SERVER_KEY belum diatur di Supabase Secrets.",
        }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const body = await req.json();
    const { order_id, gross_amount, customer_details, item_details, enabled_payments } = body;

    if (!order_id || !gross_amount) {
      return new Response(
        JSON.stringify({ error: "order_id dan gross_amount wajib diisi" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const authString = btoa(`${serverKey}:`);
    const midtransUrl = "https://app.sandbox.midtrans.com/snap/v1/transactions";

    const payload: Record<string, unknown> = {
      transaction_details: {
        order_id,
        gross_amount: Math.round(Number(gross_amount)),
      },
      credit_card: {
        secure: true,
      },
    };

    if (customer_details) payload.customer_details = customer_details;
    if (item_details) payload.item_details = item_details;
    if (enabled_payments && Array.isArray(enabled_payments) && enabled_payments.length > 0) {
      payload.enabled_payments = enabled_payments;
    }

    const response = await fetch(midtransUrl, {
      method: "POST",
      headers: {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Authorization": `Basic ${authString}`,
      },
      body: JSON.stringify(payload),
    });

    const data = await response.json();

    if (!response.ok) {
      return new Response(
        JSON.stringify({ error: data.error_messages || "Midtrans Sandbox API Error", detail: data }),
        { status: response.status, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    return new Response(
      JSON.stringify({
        token: data.token,
        redirect_url: data.redirect_url,
        order_id,
        environment: "sandbox",
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ error: String(error) }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
