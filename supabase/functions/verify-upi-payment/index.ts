import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

serve(async (req) => {
  const authHeader = req.headers.get("Authorization")
  if (!authHeader) return new Response("Unauthorized", { status: 401 })

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )

  const { upiPaymentId, transactionId, callbackParams } = await req.json()

  const status = callbackParams?.Status?.toUpperCase()
  const upiTxnId = callbackParams?.txnId
  const upiRefId = callbackParams?.txnRef

  const verifiedStatus = status === "SUCCESS" ? "success"
    : (status === "FAILURE" || status === "FAILED") ? "failed"
    : "pending"

  await supabase.from("upi_payments").update({
    upi_transaction_id: upiTxnId,
    upi_ref_id: upiRefId,
    callback_status: status,
    verified_status: verifiedStatus,
    verified_at: new Date().toISOString(),
    raw_callback_params: callbackParams
  }).eq("id", upiPaymentId)

  if (verifiedStatus === "success" && transactionId) {
    await supabase.from("transactions").update({
      status: "completed",
      upi_transaction_id: upiTxnId,
      upi_ref_id: upiRefId,
      updated_at: new Date().toISOString()
    }).eq("id", transactionId)
  }

  return new Response(
    JSON.stringify({ verifiedStatus, upiTxnId, upiRefId }),
    { headers: { "Content-Type": "application/json" } }
  )
})
