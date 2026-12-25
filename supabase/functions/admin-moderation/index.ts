import { createClient } from "npm:@supabase/supabase-js@2.98.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Cache-Control": "no-store",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isUuid(value: unknown): value is string {
  return typeof value === "string" &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
}

const USER_ACTIONS = new Set([
  "approve_provider",
  "ban_user",
  "unban_user",
  "soft_delete_user",
]);
const SERVICE_ACTIONS = new Set([
  "approve_service",
  "hide_service",
  "show_service",
  "delete_service",
]);

async function handleRequest(req: Request): Promise<Response> {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  const authorization = req.headers.get("Authorization");
  const token = authorization?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!token) return json({ error: "Authentication is required." }, 401);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const publishableKey = Deno.env.get("SUPABASE_ANON_KEY") ??
    Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !publishableKey || !serviceRoleKey) {
    return json({ error: "Admin moderation is not configured." }, 503);
  }

  const authClient = createClient(supabaseUrl, publishableKey, {
    global: { headers: { Authorization: `Bearer ${token}` } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: authData, error: authError } = await authClient.auth.getUser(token);
  if (authError || !authData.user) {
    return json({ error: "Your session is invalid or expired." }, 401);
  }

  const serviceClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: admin, error: adminError } = await serviceClient
    .from("gighub_admin_users")
    .select("user_id")
    .eq("user_id", authData.user.id)
    .eq("active", true)
    .maybeSingle();

  if (adminError) {
    console.error("Admin allowlist lookup failed:", adminError.message);
    return json({ error: "Could not verify administrator access." }, 500);
  }
  if (!admin) return json({ error: "Administrator access is not enabled for this account." }, 403);

  let payload: unknown;
  try {
    payload = await req.json();
  } catch {
    return json({ error: "Request body must be valid JSON." }, 400);
  }
  if (!isRecord(payload) || typeof payload.action !== "string") {
    return json({ error: "A valid action is required." }, 400);
  }

  if (payload.action === "check_access") return json({ isAdmin: true });

  if (payload.action === "list_data") {
    const [usersResult, servicesResult] = await Promise.all([
      serviceClient
        .from("profiles")
        .select("id, full_name, user_type, is_banned, is_approved, is_deleted")
        .order("created_at", { ascending: false }),
      serviceClient
        .from("services")
        .select("id, title, status, is_active")
        .order("created_at", { ascending: false }),
    ]);

    if (usersResult.error || servicesResult.error) {
      console.error("Admin data load failed:", usersResult.error?.message, servicesResult.error?.message);
      return json({ error: "Could not load moderation data." }, 500);
    }
    return json({ users: usersResult.data ?? [], services: servicesResult.data ?? [] });
  }

  const action = payload.action;
  if (!USER_ACTIONS.has(action) && !SERVICE_ACTIONS.has(action)) {
    return json({ error: "Unsupported moderation action." }, 400);
  }
  if (!isUuid(payload.targetId)) return json({ error: "A valid target ID is required." }, 400);

  const targetId = payload.targetId;
  const isUserAction = USER_ACTIONS.has(action);
  let targetUserId: string | null = null;

  if (isUserAction) {
    const { data: target, error } = await serviceClient
      .from("profiles")
      .select("id, user_id, user_type, role, is_admin")
      .eq("id", targetId)
      .maybeSingle();
    if (error) return json({ error: "Could not verify the target user." }, 500);
    if (!target) return json({ error: "User was not found." }, 404);
    targetUserId = target.user_id;

    if (target.user_id === authData.user.id) {
      return json({ error: "You cannot moderate your own administrator account." }, 403);
    }
    if (target.user_type === "admin" || target.role === "admin" || target.is_admin === true) {
      return json({ error: "Administrator accounts cannot be moderated from this screen." }, 403);
    }
    if (action === "approve_provider" && target.user_type !== "provider") {
      return json({ error: "Only provider accounts can be approved." }, 400);
    }
  } else {
    const { data: target, error } = await serviceClient
      .from("services")
      .select("id")
      .eq("id", targetId)
      .maybeSingle();
    if (error) return json({ error: "Could not verify the target service." }, 500);
    if (!target) return json({ error: "Service was not found." }, 404);
  }

  const { data: audit, error: auditError } = await serviceClient
    .from("admin_moderation_audit")
    .insert({
      actor_user_id: authData.user.id,
      action,
      target_type: isUserAction ? "user" : "service",
      target_id: targetId,
      outcome: "pending",
    })
    .select("id")
    .single();

  if (auditError || !audit) {
    console.error("Admin audit record could not be created:", auditError?.message);
    return json({ error: "Moderation action was not started because its audit record could not be created." }, 500);
  }

  let mutationError: { message: string } | null = null;
  let affected = false;

  if (action === "approve_provider") {
    const result = await serviceClient.from("profiles")
      .update({ is_approved: true }).eq("id", targetId).select("id").maybeSingle();
    mutationError = result.error;
    affected = Boolean(result.data);
  } else if (action === "ban_user" || action === "unban_user" || action === "soft_delete_user") {
    const changes = action === "ban_user"
      ? { is_banned: true }
      : action === "unban_user"
      ? { is_banned: false }
      : { is_deleted: true };
    const result = await serviceClient.from("profiles")
      .update(changes).eq("id", targetId).select("id").maybeSingle();
    mutationError = result.error;
    affected = Boolean(result.data);
  } else if (action === "approve_service") {
    const result = await serviceClient.from("services")
      .update({ status: "approved", is_active: true }).eq("id", targetId).select("id").maybeSingle();
    mutationError = result.error;
    affected = Boolean(result.data);
  } else if (action === "hide_service" || action === "show_service") {
    const result = await serviceClient.from("services")
      .update({ is_active: action === "show_service" }).eq("id", targetId).select("id").maybeSingle();
    mutationError = result.error;
    affected = Boolean(result.data);
  } else if (action === "delete_service") {
    const result = await serviceClient.from("services")
      .delete().eq("id", targetId).select("id").maybeSingle();
    mutationError = result.error;
    affected = Boolean(result.data);
  }

  const outcome = mutationError || !affected ? "failed" : "succeeded";
  const { error: auditUpdateError } = await serviceClient
    .from("admin_moderation_audit")
    .update({ outcome, completed_at: new Date().toISOString() })
    .eq("id", audit.id);

  if (auditUpdateError) {
    console.error("Admin audit completion update failed:", auditUpdateError.message);
    return json({
      error: outcome === "succeeded"
        ? "The moderation change was applied, but its audit completion could not be recorded. Contact an administrator."
        : "The moderation change failed and its audit status could not be updated.",
    }, 500);
  }

  if (mutationError) {
    console.error("Admin moderation mutation failed:", mutationError.message);
    return json({ error: "The moderation change could not be applied." }, 500);
  }
  if (!affected) return json({ error: "No matching record was changed." }, 404);

  return json({ success: true, action, targetId });
}

Deno.serve(handleRequest);
