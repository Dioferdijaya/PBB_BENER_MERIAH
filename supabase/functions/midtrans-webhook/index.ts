// @ts-nocheck
// Supabase Edge Function: Midtrans Sandbox Notification Webhook
// Deploy via Supabase Dashboard -> Edge Functions -> Create Function: "midtrans-webhook"
// PENTING: Matikan toggle "Verify JWT" pada fungsi ini di Supabase Dashboard!

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

async function sha512(message: string): Promise<string> {
  const msgBuffer = new TextEncoder().encode(message);
  const hashBuffer = await crypto.subtle.digest("SHA-512", msgBuffer);
  const hashArray = Array.from(new Uint8Array(hashBuffer));
  return hashArray.map((b) => b.toString(16).padStart(2, "0")).join("");
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  try {
    const notification = await req.json();
    const {
      order_id,
      status_code,
      gross_amount,
      signature_key,
      transaction_status,
      fraud_status,
      payment_type,
    } = notification;

    const serverKey = Deno.env.get("MIDTRANS_SERVER_KEY") ?? "";
    if (serverKey && signature_key) {
      const expectedSig = await sha512(`${order_id}${status_code}${gross_amount}${serverKey}`);
      if (expectedSig !== signature_key) {
        return new Response(JSON.stringify({ error: "Invalid signature key" }), { status: 403 });
      }
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    let newStatus = "pending";
    if (transaction_status === "capture") {
      newStatus = fraud_status === "accept" ? "berhasil" : "pending";
    } else if (transaction_status === "settlement") {
      newStatus = "berhasil";
    } else if (["cancel", "deny"].includes(transaction_status)) {
      newStatus = "gagal";
    } else if (transaction_status === "expire") {
      newStatus = "kadaluarsa";
    }

    const updatePayload: Record<string, unknown> = {
      status: newStatus,
      payment_gateway_response: notification,
    };
    if (newStatus === "berhasil") {
      updatePayload.tanggal_pembayaran = new Date().toISOString();
    }
    if (payment_type) {
      updatePayload.metode_pembayaran = `midtrans_${payment_type}`;
    }

    const { data: txRows, error: txErr } = await supabase
      .from("transaksi_pembayaran")
      .update(updatePayload)
      .or(`nomor_transaksi.eq.${order_id},nomor_transaksi.like.${order_id}-%`)
      .select("tagihan_id");

    if (txErr) {
      return new Response(JSON.stringify({ error: txErr.message }), { status: 500 });
    }

    if (newStatus === "berhasil" && txRows && txRows.length > 0) {
      const tagihanIds = [...new Set(txRows.map((r) => r.tagihan_id).filter(Boolean))];
      if (tagihanIds.length > 0) {
        await supabase
          .from("tagihan_pajak")
          .update({ status: "lunas" })
          .in("id", tagihanIds);
      }
    }

    return new Response(JSON.stringify({ ok: true, status: newStatus }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  } catch (error) {
    return new Response(JSON.stringify({ error: String(error) }), { status: 500 });
  }
});
