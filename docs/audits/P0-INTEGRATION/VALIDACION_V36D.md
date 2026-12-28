# SavorSync V3.6-D · Remediación y validación integral

**NO-GO para producción.** Base `b7712cd5bbea964d86d0423cf97b63ba4c04dfb2`. Rama `fix/savorsync-remediation-v3`.

## Alcance verificado y controles de despliegue

- **Manifest.** `mobile/web/index.html` limita `crossorigin="use-credentials"` al enlace de `manifest.json` del mismo origen. La prueba del propietario en V3.6-C devolvió redirección opaca con credenciales omitidas y 200 con credenciales del mismo origen. La prueba de la etiqueta en un Preview desplegado requiere la sesión Vercel del propietario. El manifest público anterior devolvió 200. Se conserva la protección del Preview.
- **CORS.** Spring conserva coincidencia de orígenes explícitos y los encabezados y métodos de su contrato. Al arrancar rechaza orígenes con comodines, credenciales, rutas, consultas o fragmentos. Se conserva `APP_CORS_ALLOWED_ORIGINS` como configuración operativa. Los valores de pruebas son orígenes reservados `example.test`. El backend activo de Render conserva su configuración. Sin un backend Preview autorizado, la validación Web → API desde Vercel Preview sigue bloqueada por el rechazo previamente observado en Render.
- **JDBC.** El propietario confirmó que el host, puerto, esquema y usuario guardados en Render coinciden con Aiven. El estado de aplicación de esos parámetros al despliegue activo sigue sin confirmarse. `200 UP` demuestra que la instancia consultó su base configurada. La confirmación pendiente requiere cotejar la revisión en servicio o sus registros sanitizados, sin volcar variables ni credenciales.
- **Publicación restringida.** El propietario confirmó Auto-Deploy Off en Render y rama `main` Production y rama de remediación Preview en Vercel. Esta validación no usa Manual Deploy, Deploy Hook ni promoción, ni modifica el backend activo.

## Resultados

| Prueba | Resultado |
| --- | --- |
| Java y JAR | Gradle `test bootJar` exitoso. Los XML registran 118 casos, 94 aprobados, 0 fallos, 0 errores y 24 omitidos. Las comprobaciones que requieren MySQL no se repitieron con un backend adicional. |
| Política CORS y autorización | Los 12 casos de `AuthorizationMvcTest` pasaron. Las sondas OPTIONS comprobaron dos orígenes exactos, seis métodos, Authorization, Content-Type, X-Platform y Vary. Se rechazaron origen ajeno, sufijo impostor, origen nulo, TRACE, cabecera no autorizada y configuración con comodín o ruta. |
| Flutter | 11 pruebas aprobadas. Web release compilado con el API base autorizado. El HTML generado incluye el atributo del manifest. |
| Chrome | <!-- BROWSER_FINAL --> |
| CORS remoto desde Preview | Bloqueado. La corrección local queda verificada con fixtures. El backend activo de Render se conserva, incluidos sus orígenes. |
| Registro, OTP y sesión remota | Pendientes. La consola se detuvo antes de registrar la cuenta. |
| Git y secretos | `git diff --check` pasó. El runner registra solo etiquetas, códigos y tiempos. No invoca una API de credenciales ni escribe contraseñas, OTP, tokens o cuerpos de respuesta en la evidencia. |

## Cuenta sintética y permisos

Se abrió una consola independiente con el [runner de un solo registro](Test-V36DFixture.ps1). El runner se detuvo en `Consent`, con código 1, antes de enviar solicitudes. Por tanto, esta ejecución dejó pendientes registro, verificación OTP, ambos logins, lectura propia, privacidad del perfil, denegación administrativa y revocación. El runner acepta los datos directamente en su consola, registra únicamente resultados y cierra las sesiones que llegue a emitir. Un eventual reintento queda supeditado a continuar la intervención privada.

El rechazo de exposición de datos de otro usuario se cubre en la suite MVC mediante dos identidades sintéticas simuladas. Para una prueba remota cruzada se requiere un recurso sintético de otro titular ya existente y autorizado. La autorización de un único registro no cubre crear un segundo usuario. No se consultaron cuentas ajenas.

## Propuesta de entorno aislado

Para cerrar la integración CORS en un Preview remoto, autorizar antes un backend separado con una base sintética aislada, proveedores de correo y medios de prueba y variables independientes. Configurar únicamente el origen exacto del nuevo Preview en ese backend. Compilar un Preview con ese API base y repetir preflight de login y Bearer, rechazo de otro origen, registro/OTP, navegación y revocación. Mantener el servicio y la base productivos fuera de esta prueba. No se creó ningún entorno aislado adicional.

## Entrega

El commit queda limitado al enlace de Flutter Web, la validación CORS del backend, sus pruebas MVC, el runner privado y este informe. Se preservan los cambios locales del propietario y los informes de ejecuciones anteriores. El único destino remoto autorizado es la rama de remediación, vinculada a Preview en Vercel. La rama `main` y el despliegue de producción permanecen fuera de esta entrega.
