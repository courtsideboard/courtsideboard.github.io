// Sends due booking-open alerts. Run by .github/workflows/send-alerts.yml every 10 minutes.
// Needs secrets: SUPABASE_SERVICE_KEY, VAPID_PRIVATE_KEY. Optional: BREVO_API_KEY + ALERT_FROM_EMAIL for email.
// Never logs email addresses or keys.
import webpush from "web-push";

const URL_ = process.env.SUPABASE_URL, KEY = process.env.SUPABASE_SERVICE_KEY;
// Accept a secret pasted with its note line or stray spaces/quotes: use the last long URL-safe base64 token.
const pick = v => { const m = String(v || "").match(/[A-Za-z0-9_-]{40,}/g); return m ? m[m.length - 1] : ""; };
const VPUB = pick(process.env.VAPID_PUBLIC_KEY), VPRIV = pick(process.env.VAPID_PRIVATE_KEY);
const BREVO = process.env.BREVO_API_KEY, FROM = process.env.ALERT_FROM_EMAIL;
if (!URL_ || !KEY) { console.log("Supabase secret not set yet; nothing to do."); process.exit(0); }
let pushOn = !!(VPUB && VPRIV); const mailOn = !!(BREVO && FROM);
if (pushOn) try { webpush.setVapidDetails("https://quweining518.github.io/courtside-board/", VPUB, VPRIV); }
  catch (e) { pushOn = false; console.log("VAPID_PRIVATE_KEY secret is not a valid key; phone alerts are off until it is fixed. Email still works."); }

// New sb_secret_ keys go only in the apikey header; legacy service_role JWTs also need the Bearer header.
const H = { apikey: KEY, "Content-Type": "application/json", ...(KEY.startsWith("eyJ") ? { Authorization: "Bearer " + KEY } : {}) };
const rest = (path, opt = {}) => fetch(URL_ + "/rest/v1/" + path, { ...opt, headers: { ...H, ...(opt.headers || {}) } })
  .then(async r => { if (!r.ok) throw new Error(path.split("?")[0] + " " + r.status); return r.status === 204 ? null : r.json(); });

// With no working channel, leave alerts queued (don't mark them sent) so they go out once setup is fixed.
if (!pushOn && !mailOn) { console.log("No alert channel is set up (push key missing or invalid, no email key). Leaving alerts queued."); process.exit(0); }
const until = new Date(Date.now() + 5 * 60e3).toISOString();
const since = new Date(Date.now() - 6 * 3600e3).toISOString(); // skip alerts more than 6 h late
const due = await rest(`reminders?select=*&sent_at=is.null&fire_at=lte.${until}&fire_at=gte.${since}&order=fire_at&limit=500`);
console.log(`${due.length} alert(s) due. push=${pushOn} email=${mailOn}`);
if (!due.length) process.exit(0);

const users = [...new Set(due.map(r => r.user_id))];
const subs = pushOn ? await rest(`push_subs?select=*&user_id=in.(${users.join(",")})`) : [];
const emails = {};
if (mailOn) for (const u of users) {
  try { const r = await fetch(URL_ + "/auth/v1/admin/users/" + u, { headers: H }); if (r.ok) emails[u] = (await r.json()).email; } catch {}
}
const SITE = "https://quweining518.github.io/courtside-board/";
const esc = s => String(s || "").replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
let pushed = 0, mailed = 0, gone = 0;
for (const r of due) {
  let ok = false;
  for (const s of subs.filter(x => x.user_id === r.user_id)) {
    try {
      await webpush.sendNotification({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } },
        JSON.stringify({ title: r.title, body: r.body, url: r.url || SITE, tag: r.key }), { TTL: 3600 });
      ok = true; pushed++;
    } catch (e) {
      if (e.statusCode === 404 || e.statusCode === 410) { await rest(`push_subs?id=eq.${s.id}`, { method: "DELETE" }).catch(() => {}); gone++; }
    }
  }
  if (r.email_ok && mailOn && emails[r.user_id]) {
    const link = r.url || SITE;
    const res = await fetch("https://api.brevo.com/v3/smtp/email", {
      method: "POST", headers: { "api-key": BREVO, "Content-Type": "application/json" },
      body: JSON.stringify({
        sender: { name: "Courtside Board", email: FROM }, to: [{ email: emails[r.user_id] }], subject: r.title,
        htmlContent: `<p>${esc(r.body)}</p><p><a href="${esc(link)}">Book now</a></p><p style="color:#777;font-size:12px">You asked Courtside Board to alert you. Turn alerts off in the app (tap the class in Calendar) or untick "Also email me booking alerts" in Account. <a href="${SITE}">Open the app</a></p>`
      })
    }).catch(() => null);
    if (res && res.ok) { ok = true; mailed++; }
  }
  // Mark sent even if no channel worked, so a missing setup doesn't pile up stale alerts.
  await rest(`reminders?id=eq.${r.id}`, { method: "PATCH", body: JSON.stringify({ sent_at: new Date().toISOString() }), headers: { Prefer: "return=minimal" } });
}
console.log(`Sent ${pushed} push, ${mailed} email. Removed ${gone} expired device(s).`);
