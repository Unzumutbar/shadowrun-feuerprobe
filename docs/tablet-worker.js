// Only cache the player document. Language is selected client-side.
const page=new URL('meridian-spire-tablet.html',self.location.href);
const prefix='meridian-tablet-'+page.pathname+'-';
const version=prefix+'c62123dc708262c6';
self.addEventListener('install',event=>event.waitUntil((async()=>{
  const cache=await caches.open(version);
  await cache.add(new Request(page,{cache:'reload'}));
  await self.skipWaiting();
})()));
self.addEventListener('activate',event=>event.waitUntil((async()=>{
  for(const name of await caches.keys()){
    if(name.startsWith(prefix)&&name!==version)await caches.delete(name);
  }
  await self.clients.claim();
})()));
self.addEventListener('fetch',event=>{
  const url=new URL(event.request.url);
  if(event.request.method!=='GET'||url.origin!==page.origin||url.pathname!==page.pathname)return;
  event.respondWith((async()=>{
    const cache=await caches.open(version);
    return await cache.match(page)||fetch(event.request);
  })());
});
