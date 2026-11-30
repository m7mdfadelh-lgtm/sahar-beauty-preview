self.addEventListener("push", (event) => {
  let message = {};
  try { message = event.data?.json() ?? {}; } catch { message = { body: event.data?.text() ?? "" }; }
  const scope = self.registration.scope;
  const url = new URL(message.url || "./admin.html", scope).href;
  event.waitUntil(self.registration.showNotification(message.title || "Sahar Beauty", {
    body: message.body || "יש עדכון חדש בדאשבורד.",
    icon: new URL("./admin-icon-192.png", scope).href,
    badge: new URL("./admin-icon-192.png", scope).href,
    tag: message.tag || "sahar-admin-update",
    data: { url },
  }));
});
self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  const target = event.notification.data?.url || new URL("./admin.html", self.registration.scope).href;
  event.waitUntil((async () => {
    const clientsList = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
    for (const client of clientsList) {
      if (client.url.startsWith(self.registration.scope) && "focus" in client) {
        await client.focus();
        if ("navigate" in client) await client.navigate(target);
        return;
      }
    }
    await self.clients.openWindow(target);
  })());
});
