{{flutter_js}}
{{flutter_build_config}}
const revision = {{flutter_service_worker_version}};
for (const build of _flutter.buildConfig.builds) {
  if (build.mainJsPath) build.mainJsPath += '?rev=' + revision;
}
_flutter.loader.load({serviceWorkerSettings: {serviceWorkerVersion: revision}});
