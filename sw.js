const CACHE_NAME = 'med-24-29-offline-v117';
const PDF_CACHE = 'med-24-29-pdfs-v1';
const CORE_ASSETS = [
  './',
  './index.html',
  './manifest.json',
  './manifest-dark.json',
  './manifest-light.json',
  './manifest-warm.json',
  'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(CORE_ASSETS)).catch(() => {})
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter((k) => k !== CACHE_NAME && k !== PDF_CACHE).map((k) => caches.delete(k)));
    const pdfCache = await caches.open(PDF_CACHE);
    const pdfRequests = await pdfCache.keys();
    await Promise.all(pdfRequests.filter((req) => req.url.includes('/owner-private/') || req.url.includes('/object/sign/')).map((req) => pdfCache.delete(req)));
  })());
  self.clients.claim();
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = req.url;

  // الملفات الخاصة والروابط الموقعة لا تدخل كاش الجهاز أبداً
  if (url.includes('/owner-private/') || url.includes('/object/sign/')) return;

  // ملفات PDF من Supabase Storage: Cache-first عشان التحميل المتكرر ما يستهلكش نقل بيانات
  if (url.includes('supabase.co/storage/')) {
    event.respondWith(
      caches.open(PDF_CACHE).then(async (cache) => {
        const cached = await cache.match(req);
        if (cached) return cached;
        const res = await fetch(req);
        if (res && res.status === 200) {
          try { await cache.put(req, res.clone()); } catch {}
        }
        return res;
      })
    );
    return;
  }

  // تجاهل طلبات API بتاعة Supabase
  if (url.includes('supabase.co')) return;

  // Stale-while-revalidate للـ HTML: فتح فوري من الكاش والتحديث في الخلفية للفتحة الجاية
  if (req.mode === 'navigate' || url.endsWith('.html')) {
    event.respondWith(
      caches.open(CACHE_NAME).then(async (cache) => {
        const cached = (await cache.match(req)) || (await cache.match('./index.html'));
        const network = fetch(req.url, { cache: 'no-cache' })
          .then((res) => { if (res && res.status === 200) cache.put(req, res.clone()); return res; })
          .catch(() => null);
        if (cached) { event.waitUntil(network); return cached; }
        return (await network) || Response.error();
      })
    );
    return;
  }

  // Cache-first لباقي الملفات الثابتة
  event.respondWith(
    caches.match(req).then((cached) => {
      if (cached) return cached;
      return fetch(req)
        .then((res) => {
          if (res && res.status === 200) {
            const copy = res.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(req, copy));
          }
          return res;
        })
        .catch(() => cached);
    })
  );
});
