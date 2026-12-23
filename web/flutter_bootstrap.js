{{flutter_js}}
{{flutter_build_config}}

// Keep Flutter's CanvasKit engine assets on the app's own origin. This makes
// web startup reliable when third-party asset hosts are blocked or offline.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: 'canvaskit/',
  },
});
