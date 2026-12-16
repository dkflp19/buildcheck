// Deletes the signed-in user's account. Their favourites are deleted with
// it (on delete cascade). App stores require that users can do this.

import { createClient } from "jsr:@supabase/supabase-js@2";
import { corsHeaders, fail, json } from "../_shared/http.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  const authorization = req.headers.get("Authorization");
  if (!authorization) return fail("Sign in first.", 401);

  const url = Deno.env.get("SUPABASE_URL")!;
  // Who is asking? Checked with the caller's own token.
  const asUser = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: authorization } },
  });
  const { data, error } = await asUser.auth.getUser();
  if (error || !data.user) return fail("Sign in first.", 401);

  // Deleting a user needs the service role, which never leaves the server.
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { error: deleteError } = await admin.auth.admin.deleteUser(data.user.id);
  if (deleteError) return fail("Could not delete the account. Try again later.", 500);

  return json({ deleted: true });
});
