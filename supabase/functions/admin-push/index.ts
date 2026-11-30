import { createClient } from "npm:@supabase/supabase-js@2";
import * as webpush from "jsr:@negrel/webpush@0.5.0";

const projectUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const allowedOrigin = Deno.env.get("SITE_ORIGIN") ?? "https://m7mdfadelh-lgtm.github.io";
const cors = {
  "Access-Control-Allow-Origin": allowedOrigin,
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Cache-Control": "no-store",
  "Vary": "Origin",
};
const adminDb = createClient(projectUrl, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });
}

async function ownerEmailFromRequest(request: Request): Promise<string | null> {
  const token = request.headers.get("authorization")?.replace(/^Bearer\s+/i, "");
  const apiKey = request.headers.get("apikey");
  if (!token || !apiKey) return null;
  const response = await fetch(`${projectUrl}/auth/v1/user`, { headers: { apikey: apiKey, authorization: `Bearer ${token}` } });
  if (!response.ok) return null;
  const user = await response.json();
  if (typeof user.email !== "string") return null;
  const { data, error } = await adminDb.from("business_private_settings").select("owner_email").eq("id", 1).maybeSingle();
  if (error || !data?.owner_email || data.owner_email.toLowerCase() !== user.email.toLowerCase()) return null;
  return user.email;
}

async function ensureVapidKeys() {
  const { data, error } = await adminDb.from("admin_push_settings").select("vapid_public_key,vapid_private_keys").eq("id", 1).maybeSingle();
  if (error) throw error;
  if (data?.vapid_public_key && data?.vapid_private_keys) return data;
  const pair = await webpush.generateVapidKeys({ extractable: true });
  const privateKeys = await webpush.exportVapidKeys(pair);
  const publicKey = await webpush.exportApplicationServerKey(pair);
  const { data: saved, error: saveError } = await adminDb.from("admin_push_settings").upsert({ id: 1, vapid_public_key: publicKey, vapid_private_keys: privateKeys, updated_at: new Date().toISOString() }).select("vapid_public_key,vapid_private_keys").single();
  if (saveError) throw saveError;
  return saved;
}

async function sendToAll(payload: { title: string; body: string; url: string }, eventKey?: string) {
  const { data: rows, error } = await adminDb.from("admin_push_subscriptions").select("endpoint,subscription");
  if (error) throw error;
  if (!rows?.length) return { sent: 0 };
  if (eventKey) {
    const { error: claimed } = await adminDb.from("admin_push_events").insert({ event_key: eventKey });
    if (claimed?.code === "23505") return { sent: 0, duplicate: true };
    if (claimed) throw claimed;
  }
  const keys = await ensureVapidKeys();
  const vapidKeys = await webpush.importVapidKeys(keys.vapid_private_keys as webpush.ExportedVapidKeys, { extractable: false });
  const server = await webpush.ApplicationServer.new({ contactInformation: "https://github.com/m7mdfadelh-lgtm/sahar-beauty-preview", vapidKeys });
  let sent = 0;
  const dead: string[] = [];
  const failures: unknown[] = [];
  await Promise.all(rows.map(async (row) => {
    try {
      await server.subscribe(row.subscription as webpush.PushSubscription).pushTextMessage(JSON.stringify(payload), { ttl: 180, urgency: webpush.Urgency.High });
      sent++;
    } catch (error) {
      if (error instanceof webpush.PushMessageError && error.isGone()) dead.push(row.endpoint);
      else failures.push(error);
    }
  }));
  if (dead.length) await adminDb.from("admin_push_subscriptions").delete().in("endpoint", dead);
  if (eventKey && sent === 0 && failures.length) await adminDb.from("admin_push_events").delete().eq("event_key", eventKey);
  if (sent === 0 && failures.length) throw failures[0];
  return { sent };
}

Deno.serve(async (request: Request) => {
  const origin = request.headers.get("origin");
  if (origin && origin !== allowedOrigin) return new Response("Forbidden", { status: 403, headers: { "Cache-Control": "no-store" } });
  if (request.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (request.method !== "POST") return json({ error: "Method not allowed" }, 405);
  if (!projectUrl || !serviceKey) return json({ error: "Push service is not configured" }, 503);
  let body: Record<string, unknown>;
  try { body = await request.json(); } catch { return json({ error: "Invalid request" }, 400); }

  if (body.action === "notify") {
    const appointmentId = typeof body.appointmentId === "string" ? body.appointmentId : "";
    const event = body.event;
    if (!/^[0-9a-f-]{36}$/i.test(appointmentId) || !["new_booking", "payment_proof"].includes(String(event))) return json({ error: "Invalid notification event" }, 400);
    const { data: appointment, error } = await adminDb.from("appointments").select("id,status,proof_path").eq("id", appointmentId).maybeSingle();
    if (error || !appointment) return json({ error: "Appointment not found" }, 404);
    if (event === "new_booking" && appointment.status !== "pending") return json({ error: "Appointment is not a new request" }, 409);
    if (event === "payment_proof" && (appointment.status !== "payment_submitted" || !appointment.proof_path)) return json({ error: "No payment proof is attached" }, 409);
    try {
      const title = "Sahar Beauty";
      const message = event === "new_booking" ? "وصل طلب حجز جديد." : "وصلت صورة إثبات دفع جديدة.";
      const result = await sendToAll({ title, body: message, url: "./admin.html" }, `${event}:${appointmentId}`);
      return json({ ok: true, ...result });
    } catch (error) {
      console.error("Push delivery failed", error);
      return json({ error: "Notification delivery failed" }, 502);
    }
  }

  const email = await ownerEmailFromRequest(request);
  if (!email) return json({ error: "Owner sign-in is required" }, 401);
  if (body.action === "public_key") {
    try { const keys = await ensureVapidKeys(); return json({ publicKey: keys.vapid_public_key }); }
    catch (error) { console.error("Push key setup failed", error); return json({ error: "Could not prepare notifications" }, 500); }
  }
  if (body.action === "subscribe") {
    const subscription = body.subscription as webpush.PushSubscription | undefined;
    if (!subscription?.endpoint || !subscription?.keys?.auth || !subscription?.keys?.p256dh || subscription.endpoint.length > 4096) return json({ error: "Invalid subscription" }, 400);
    const { error } = await adminDb.from("admin_push_subscriptions").upsert({ endpoint: subscription.endpoint, subscription, updated_at: new Date().toISOString() });
    if (error) return json({ error: "Could not save this device" }, 500);
    return json({ ok: true });
  }
  if (body.action === "test") {
    try { const result = await sendToAll({ title: "Sahar Beauty", body: "ההתראות לנייד פועלות.", url: "./admin.html" }); return json({ ok: true, ...result }); }
    catch (error) { console.error("Test push failed", error); return json({ error: "Test notification failed" }, 502); }
  }
  if (body.action === "unsubscribe") {
    const endpoint = typeof body.endpoint === "string" ? body.endpoint : "";
    if (!endpoint) return json({ error: "Invalid endpoint" }, 400);
    const { error } = await adminDb.from("admin_push_subscriptions").delete().eq("endpoint", endpoint);
    return error ? json({ error: "Could not remove this device" }, 500) : json({ ok: true });
  }
  return json({ error: "Unknown action" }, 400);
});
