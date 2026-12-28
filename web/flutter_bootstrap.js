{{flutter_js}}
{{flutter_build_config}}

// serviceWorkerSettings is left out: Flutter's own worker only removes itself, and would
// take the place of sw.js. The renderer comes from this site, not from a CDN,
// so that it can be kept for use without a network.
_flutter.loader.load({ config: { canvasKitBaseUrl: 'canvaskit/' } });
