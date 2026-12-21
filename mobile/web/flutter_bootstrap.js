{{flutter_js}}
{{flutter_build_config}}

// En el laboratorio, incluso las fuentes de reserva deben respetar el origen local.
const localDemo = ['127.0.0.1', 'localhost', '[::1]'].includes(location.hostname);
_flutter.loader.load({
  config: localDemo ? {fontFallbackBaseUrl: new URL('assets/fonts/', document.baseURI).href} : {},
  serviceWorkerSettings: {serviceWorkerVersion: {{flutter_service_worker_version}}}
});
