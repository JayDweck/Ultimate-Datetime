// Keep a copy of the whole page, so that it opens without the internet.  make_site.py fills in the files and their version.
"use strict";

const PREFIX = "ultimate-datetime-", CACHE = PREFIX + "VERSION", FILES = ["FILES"];

// Get every file of a version, or keep the version before it
self.addEventListener("install", event => event.waitUntil((async () => {
  const cache = await caches.open(CACHE);
  await cache.addAll(FILES.map(name => new Request(name, { cache: "no-cache" })));
  await self.skipWaiting(); // An open page has all of its files already, and the next one is then the new version
})()));

// Other projects can have pages and copies at the same address, so only delete ours
self.addEventListener("activate", event => event.waitUntil((async () => {
  for (const name of await caches.keys()) if (name.startsWith(PREFIX) && name !== CACHE) await caches.delete(name);
  await self.clients.claim();
})()));

self.addEventListener("fetch", event => {
  if (event.request.method !== "GET") return;
  event.respondWith((async () => {
    const saved = await (await caches.open(CACHE)).match(event.request, { ignoreSearch: true });
    return saved || fetch(event.request);
  })());
});
