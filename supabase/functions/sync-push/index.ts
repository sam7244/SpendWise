import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

serve(async (req) => {
  const authHeader = req.headers.get("Authorization")
  if (!authHeader) return new Response("Unauthorized", { status: 401 })

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )

  // Verify user
  const { data: { user }, error } = await supabase.auth.getUser(
    authHeader.replace("Bearer ", "")
  )
  if (error || !user) return new Response("Unauthorized", { status: 401 })

  // Payload: [{ tablename: string, changes: [{ id, ...changedFields }] }]
  const payload: Array<{ tablename: string, changes: Record<string, unknown>[] }> = await req.json()

  const allowedTables = ["transactions", "budgets", "upi_payments"]

  for (const { tablename, changes } of payload) {
    // Security: only allow known tables
    if (!allowedTables.includes(tablename)) continue

    // Inject userId from auth — client cannot spoof ownership
    const securedChanges = changes.map(row => ({
      ...row,
      user_id: user.id
    }))

    const { error: upsertError } = await supabase
      .from(tablename)
      .upsert(securedChanges, {
        onConflict: "id",
        ignoreDuplicates: false
      })

    if (upsertError) {
      console.error(`Upsert failed for ${tablename}:`, upsertError)
      return new Response(
        JSON.stringify({ error: upsertError.message, table: tablename }),
        { status: 500 }
      )
    }
  }

  return new Response(JSON.stringify({ ok: true }), {
    headers: { "Content-Type": "application/json" }
  })
})
