// @ts-nocheck
// Supabase Edge Function: Cek Status Transaksi Langsung ke Midtrans Sandbox API
// Deploy via Supabase Dashboard -> Edge Functions -> Create Function: "midtrans-status"

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY");
    if (!serverKey) {
      return new Response(
        JSON.stringify({ error: "MIDTRANS_SERVER_KEY belum diatur di Supabase Secrets." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const { order_id } = await req.json();
    if (!order_id) {
      return new Response(
        JSON.stringify({ error: "order_id wajib diisi" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const authString = btoa(`${serverKey}:`);
    const statusUrl = `https://api.sandbox.midtrans.com/v2/${encodeURIComponent(order_id)}/status`;

    const response = await fetch(statusUrl, {
      method: "GET",
      headers: {
        "Accept": "application/json",
        "Authorization": `Basic ${authString}`,
      },
    });

    const data = await response.json();
    const txStatus = data.transaction_status;
    const fraudStatus = data.fraud_status;

    let mappedStatus = "pending";
    if (txStatus === "capture") {
      mappedStatus = fraudStatus === "accept" ? "berhasil" : "pending";
    } else if (txStatus === "settlement") {
      mappedStatus = "berhasil";
    } else if (["cancel", "deny"].includes(txStatus)) {
      mappedStatus = "gagal";
    } else if (txStatus === "expire") {
      mappedStatus = "kadaluarsa";
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    if (supabaseUrl && supabaseServiceKey && mappedStatus !== "pending") {
      const supabase = createClient(supabaseUrl, supabaseServiceKey);
      const updateData: Record<string, unknown> = {
        status: mappedStatus,
        payment_gateway_response: data,
      };
      if (mappedStatus === "berhasil") {
        updateData.tanggal_pembayaran = new Date().toISOString();
      }

      const { data: txRows } = await supabase
        .from("transaksi_pembayaran")
        .update(updateData)
        .or(`nomor_transaksi.eq.${order_id},nomor_transaksi.like.${order_id}-%`)
        .select("tagihan_id");

      if (mappedStatus === "berhasil" && txRows && txRows.length > 0) {
        const tagihanIds = [...new Set(txRows.map((r) => r.tagihan_id).filter(Boolean))];
        if (tagihanIds.length > 0) {
          await supabase
            .from("tagihan_pajak")
            .update({ status: "lunas" })
            .in("id", tagihanIds);
        }
      }
    }

    return new Response(
      JSON.stringify({
        order_id,
        status: mappedStatus,
        transaction_status: txStatus,
        raw: data,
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
