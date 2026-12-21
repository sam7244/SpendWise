import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

// Receives the CDC payload built by PayloadGenerator on the device:
// [{ tablename, changes: [{ id, ...changedFields (snake_case) }], deletes?: [id] }]
//
// A change only carries the fields that changed, so a plain upsert is not safe:
// PostgREST fills the missing columns of a bulk upsert with NULL/defaults and would
// overwrite them, and a partial INSERT fails NOT NULL checks. Each change is therefore
// applied as an UPDATE of the user's own row, falling back to an INSERT when the row
// does not exist yet (a row created offline arrives with every column, from the INSERT trigger).

type Change = Record<string, unknown> & { id?: string }
type TablePayload = { tablename: string, changes?: Change[], deletes?: string[] }

const allowedTables = ["transactions", "budgets", "upi_payments"]

// Columns the client may never set
const protectedColumns = ["user_id", "userId", "created_at"]

serve(async (req) => {
  const authHeader = req.headers.get("Authorization")
  if (!authHeader) return new Response("Unauthorized", { status: 401 })

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )

  const { data: { user }, error } = await supabase.auth.getUser(
    authHeader.replace("Bearer ", "")
  )
  if (error || !user) return new Response("Unauthorized", { status: 401 })

  let payload: TablePayload[]
  try {
    payload = await req.json()
  } catch {
    return json({ error: "Invalid JSON" }, 400)
  }
  if (!Array.isArray(payload)) return json({ error: "Payload must be an array" }, 400)

  for (const { tablename, changes = [], deletes = [] } of payload) {
    // Security: only allow known tables
    if (!allowedTables.includes(tablename)) continue

    for (const change of changes) {
      const id = change.id
      if (typeof id !== "string" || id.length === 0) continue

      const fields: Record<string, unknown> = { ...change }
      delete fields.id
      for (const column of protectedColumns) delete fields[column]

      // 1. Update the row if it exists and belongs to this user
      if (Object.keys(fields).length > 0) {
        const { data: updated, error: updateError } = await supabase
          .from(tablename)
          .update(fields)
          .eq("id", id)
          .eq("user_id", user.id)
          .select("id")

        if (updateError) return failure(tablename, id, updateError.message)
        if (updated && updated.length > 0) continue
      }

      // 2. Not there yet — insert it, owned by the authenticated user
      const { error: insertError } = await supabase
        .from(tablename)
        .insert({ ...fields, id, user_id: user.id })

      if (insertError) {
        // 23505 = unique violation: the id exists but belongs to another user, or a
        // concurrent push already inserted it — never overwrite someone else's row
        if (insertError.code === "23505") {
          const { data: existing } = await supabase
            .from(tablename).select("user_id").eq("id", id).maybeSingle()
          if (existing?.user_id === user.id) continue
        }
        return failure(tablename, id, insertError.message)
      }
    }

    if (deletes.length > 0) {
      const { error: deleteError } = await supabase
        .from(tablename)
        .delete()
        .in("id", deletes)
        .eq("user_id", user.id)

      if (deleteError) return failure(tablename, deletes.join(","), deleteError.message)
    }
  }

  return json({ ok: true })
})

function failure(table: string, id: string, message: string): Response {
  console.error(`sync-push failed for ${table}/${id}: ${message}`)
  return json({ error: message, table, id }, 500)
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" }
  })
}
