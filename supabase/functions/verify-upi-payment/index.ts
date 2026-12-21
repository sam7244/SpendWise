import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

// Records the UPI app's callback result for a payment owned by the caller.
// Note: a UPI intent callback is reported by the client. Treat it as provisional —
// a production integration confirms the status with the PSP / bank before settling.

serve(async (req) => {
  const authHeader = req.headers.get("Authorization")
  if (!authHeader) return new Response("Unauthorized", { status: 401 })

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )

  const { data: { user }, error: userError } = await supabase.auth.getUser(
    authHeader.replace("Bearer ", "")
  )
  if (userError || !user) return new Response("Unauthorized", { status: 401 })

  const { upiPaymentId, callbackParams } = await req.json()
  if (typeof upiPaymentId !== "string") return json({ error: "upiPaymentId is required" }, 400)

  // The payment must belong to the caller — the linked transaction comes from the
  // server row, never from the request body
  const { data: payment, error: paymentError } = await supabase
    .from("upi_payments")
    .select("id, transaction_id, verified_status")
    .eq("id", upiPaymentId)
    .eq("user_id", user.id)
    .maybeSingle()

  if (paymentError) return json({ error: paymentError.message }, 500)
  if (!payment) return json({ error: "Payment not found" }, 404)

  // Already settled — idempotent replay of the callback
  if (payment.verified_status !== "pending") {
    return json({ verifiedStatus: payment.verified_status })
  }

  const status = String(callbackParams?.Status ?? "").toUpperCase()
  const responseCode = callbackParams?.responseCode
  const upiTxnId = callbackParams?.txnId ?? null
  const upiRefId = callbackParams?.txnRef ?? null

  const verifiedStatus = (status === "SUCCESS" || responseCode === "00") ? "success"
    : (status === "FAILURE" || status === "FAILED") ? "failed"
    : "pending"

  const now = new Date().toISOString()

  const { error: updateError } = await supabase.from("upi_payments").update({
    upi_transaction_id: upiTxnId,
    upi_ref_id: upiRefId,
    callback_status: status || null,
    verified_status: verifiedStatus,
    verified_at: verifiedStatus === "pending" ? null : now,
    raw_callback_params: callbackParams ?? null
  }).eq("id", upiPaymentId).eq("user_id", user.id)

  if (updateError) return json({ error: updateError.message }, 500)

  if (payment.transaction_id && verifiedStatus !== "pending") {
    // Realtime pushes this UPDATE to the device → dashboard balance updates live
    const { error: txError } = await supabase.from("transactions").update({
      status: verifiedStatus === "success" ? "completed" : "failed",
      upi_transaction_id: upiTxnId,
      upi_ref_id: upiRefId,
      updated_at: now
    }).eq("id", payment.transaction_id).eq("user_id", user.id)

    if (txError) return json({ error: txError.message }, 500)
  }

  return json({ verifiedStatus, upiTxnId, upiRefId })
})

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" }
  })
}
