import { supabase } from "@/lib/supabaseClient";

export async function invokeAdminModeration(payload) {
  const { data, error } = await supabase.functions.invoke("admin-moderation", {
    body: payload,
  });

  if (error) {
    throw new Error(data?.error || error.message || "Admin moderation request failed.");
  }
  if (data?.error) throw new Error(data.error);
  return data;
}
