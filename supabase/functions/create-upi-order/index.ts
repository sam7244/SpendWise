import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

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

  const { amount, note, categoryId } = await req.json()
  if (typeof amount !== "number" || !(amount > 0)) {
    return new Response(JSON.stringify({ error: "amount must be a positive number" }), { status: 400 })
  }

  const clientId = crypto.randomUUID()

  const { data: transaction, error: txError } = await supabase
    .from("transactions")
    .insert({
      user_id: user.id,
      category_id: categoryId ?? null,
      title: note || "UPI Payment",
      amount,
      type: "debit",          // money leaving the user's account — an expense
      payment_method: "upi",
      status: "pending",
      client_id: clientId
    })
    .select()
    .single()

  if (txError) return new Response(JSON.stringify({ error: txError.message }), { status: 500 })

  const { data: upiPayment, error: upiError } = await supabase
    .from("upi_payments")
    .insert({
      user_id: user.id,
      transaction_id: transaction.id,
      amount,
      payee_upi: Deno.env.get("MERCHANT_UPI_ID") ?? "test@upi",
      verified_status: "pending"
    })
    .select()
    .single()

  if (upiError) return new Response(JSON.stringify({ error: upiError.message }), { status: 500 })

  return new Response(
    JSON.stringify({
      transactionId: transaction.id,
      upiPaymentId: upiPayment.id,
      clientId,
      merchantUpiId: Deno.env.get("MERCHANT_UPI_ID") ?? "test@upi",
      merchantName: "SpendWise"
    }),
    { headers: { "Content-Type": "application/json" } }
  )
})
