'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"canvaskit/chromium/canvaskit.js.symbols": "a012ed99ccba193cf96bb2643003f6fc",
"canvaskit/chromium/canvaskit.js": "671c6b4f8fcc199dcc551c7bb125f239",
"canvaskit/chromium/canvaskit.wasm": "b1ac05b29c127d86df4bcfbf50dd902a",
"canvaskit/canvaskit.js.symbols": "48c83a2ce573d9692e8d970e288d75f7",
"canvaskit/skwasm.js": "694fda5704053957c2594de355805228",
"canvaskit/skwasm.wasm": "9f0c0c02b82a910d12ce0543ec130e60",
"canvaskit/skwasm.worker.js": "89990e8c92bcb123999aa81f7e203b1c",
"canvaskit/skwasm.js.symbols": "262f4827a1317abb59d71d6c587a93e2",
"canvaskit/canvaskit.js": "66177750aff65a66cb07bb44b8c6422b",
"canvaskit/canvaskit.wasm": "1f237a213d7370cf95f443d896176460",
"version.json": "a85de1b34930f3eb592013c0c00dade9",
"flutter_bootstrap.js": "a537300a3ba92056a523aa7a9af3f0ca",
"assets/NOTICES": "37def041c997a1347a004166db4c82ea",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "e986ebe42ef785b27164c36a9abc7818",
"assets/FontManifest.json": "69a95fcd8f9323d15f7fee19ff49f667",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/fonts/MaterialIcons-Regular.otf": "8d2ae008af84c18fc0e1a6a496661e92",
"assets/AssetManifest.json": "7403b18827b8eeb8d761b25629408487",
"assets/assets/fonts/Cairo-SemiBold.ttf": "adff95d013aa1f083af7f4d3d3d761bc",
"assets/assets/fonts/Cairo-Bold.ttf": "220673de9aa5bc38e66a66beea6608fe",
"assets/assets/fonts/Cairo-Medium.ttf": "cf768d00d63e72e3c43fde1518e56238",
"assets/assets/fonts/Cairo-Regular.ttf": "607cc2dbf5d66d01c2ff752907a63877",
"assets/assets/images/app-icon.png": "226384a0c45dfe6c59c3075f8b82626a",
"assets/assets/content/v3a-c1.json": "dee59ad223fb8b8acb67aff232a82f8c",
"assets/assets/content/v2-c4.json": "034e8a976e901354f9efd35ac2319aaa",
"assets/assets/content/quick_references.json": "5eecc5491ce0e4448e788a6863c10e0f",
"assets/assets/content/v1-c1.json": "a8c1fd1b3d7eb24a28fc1bc614ff54b4",
"assets/assets/content/v1-c7.json": "0ea48f3052fe3c71dea8cb22c20e48e0",
"assets/assets/content/v5-c2.json": "5b433b6b8d9ac0b8783713dafdb4515b",
"assets/assets/content/v4-c5.json": "d51a1fba5ed825c06179405fef707975",
"assets/assets/content/v4-c4.json": "057f3c46d89ee0b3acfcd2afcb72e53d",
"assets/assets/content/v3a-c3.json": "4dc74de906b7bb642999a04eff606dea",
"assets/assets/content/v3b-c2.json": "3f9fff6af04192f84fb7135253f95822",
"assets/assets/content/v3a-c2.json": "c27f55e1d6476360b1a2e370562c6ca2",
"assets/assets/content/v1-c6.json": "3f1fea35c4faa02fd40c26869269056b",
"assets/assets/content/v3b-c3.json": "51af0c8dd8f0481bc3a3d9c7165ac079",
"assets/assets/content/v1-c5.json": "c986b3c38e05cf78f1851d657a904454",
"assets/assets/content/v3b-c1.json": "6323681e52986ebe9d6295680137f1c7",
"assets/assets/content/volumes.json": "7f346c4f04eac91c03d5e34c33d5aba7",
"assets/assets/content/v1-c4.json": "bc21da8ebb93cb828cfeb4d172f15a39",
"assets/assets/content/v7-c4.json": "03a2900dcb77330a43384ae5aba1fa09",
"assets/assets/content/v3b-c4.json": "6021393c4e3e2d90e25d234c52a18c1a",
"assets/assets/content/v5-c3.json": "891692cfdcd5f42ab8b0c24cb3a5f416",
"assets/assets/content/v5-c4.json": "388ff8eb1b97b161f2779480a9a07fdf",
"assets/assets/content/v5-c1.json": "694cd5d89a90d23e30f49191ec241f42",
"assets/assets/content/v2-c3.json": "8b34e53a1a304509e94c6dd9e95d21d9",
"assets/assets/content/v5-c5.json": "c4824158c88e1df3a46257a932b4b699",
"assets/assets/content/v2-c2.json": "6d00d7e148c12d024bdd548a80e02b8f",
"assets/assets/content/v4-c3.json": "a9dadfc3a01758e014ba28d272282ded",
"assets/assets/content/v3a-c4.json": "1d1f30a881bb57fa1c924662427caa4e",
"assets/assets/content/v2-c1.json": "729f2dcd90e519530909b82f7890beb6",
"assets/assets/content/v1-c2.json": "b700f91203c280050904112ff7a77477",
"assets/assets/content/v6-c4.json": "ea1911cfd585962a3e8cc7f1cae37ae4",
"assets/assets/content/v7-c5.json": "dbb2a8438bace46660c382f27c77e8d8",
"assets/assets/content/v2-c5.json": "5901e4d9453e73528450a658aadc6986",
"assets/assets/content/v4-c1.json": "f2ccac896b263101991b18e5e7258e88",
"assets/assets/content/v7-c2.json": "348c497bb78f774218e69dfe9f1c7a20",
"assets/assets/content/v4-c2.json": "677d81eb80dde7b0b111900cbc20586c",
"assets/assets/content/v7-c1.json": "75cd34714bf53d80ec25c529007015e2",
"assets/assets/content/v2-c6.json": "f5322e1ee8d626cff6907faca6e13a32",
"assets/assets/content/v4-c6.json": "03beabff3d9129a06c5d0565643bd1e8",
"assets/assets/content/v6-c1.json": "b8049135f3d4b4490e6aef80c742a825",
"assets/assets/content/v6-c2.json": "adcac0cf200af2df3ed887ef147d7aad",
"assets/assets/content/v7-c3.json": "bff7e71990950f4cbdcceb838980c4d9",
"assets/assets/content/v6-c3.json": "26cbfebe487b44edf86bb30639699717",
"assets/assets/content/v1-c3.json": "d2e5bfa26ab17b634482cc825ada9f81",
"assets/assets/content/v3a-c5.json": "39240cfddff11d2ab5baa5ca6a0f9d57",
"assets/AssetManifest.bin": "a43f5d735cd193eb7f8e1970c459da15",
"assets/AssetManifest.bin.json": "1f2d9d7b26e2ddb55f493b38caea66d8",
"index.html": "b5c62c65a969db072d37fcddf150ba83",
"/": "b5c62c65a969db072d37fcddf150ba83",
"manifest.json": "7fe5d86a6b9c3fc56f37062c7344ab95",
"main.dart.js": "b65774314bf7967928988097f5ccc49e",
"flutter.js": "f393d3c16b631f36852323de8e583132"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
