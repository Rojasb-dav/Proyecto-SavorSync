# Historial técnico de SavorSync

> Bitácora de las etapas de desarrollo hasta DEMO-06.3, de diciembre de 2026. Era el README del proyecto y se conserva como evidencia: sus pendientes y estados corresponden a esas fechas. El estado vigente está en el [README](../README.md).

SavorSync, también llamado Foodies, es un proyecto de grado de Ingeniería de Software. Conecta a la comunidad gastronómica de Bogotá con restaurantes y contempla herramientas de gestión e inteligencia de negocios. El alcance académico abarca RF01–RF11, UC-01 a UC-14 y los requisitos no funcionales del manual técnico.

**DEMO-06.3 en aceptación local. P0 sigue abierto.** Rama `checkpoint/demo-06.1`. Consultar [trazabilidad y guía de aceptación](DEMO-06.3.md), [histórico DEMO-06.2](DEMO-06.2.md), [contratos](API_CONTRACTS.md) y [preparación local V11](INFRASTRUCTURE_CONFIGURATION.md). Los resultados anteriores de V9 identifican el punto de partida. La aceptación del QR anterior no acredita el nuevo control de ingreso. El backend mantiene Java 17 y Spring Boot 4.1.3, actualiza JJWT y Cloudinary, acota la lectura de JSON y conserva TLS, Hibernate validate y Flyway desactivado en producción. El [informe V3.6-C](audits/V3.6-C/IMPLEMENTACION_Y_EVIDENCIAS.md) documenta las verificaciones, el rendimiento y los bloqueantes de despliegue.

## Arquitectura y perfiles

- `mobile/` contiene el cliente Flutter para Android y Web. Web incluye los paneles de administración y moderación. iOS conserva el proyecto de plataforma y queda sin validar en macOS.
- `backend/backend/` contiene la API REST en Java 17 y Spring Boot, con JWT, BCrypt, sesiones persistidas y MySQL gestionado mediante Flyway. La API usa `/api/v1` y el chequeo de salud se publica en `/actuator/health`.
- La infraestructura prevista usa Render para el backend, Vercel para Web, Aiven para MySQL, Brevo HTTPS para correo y Cloudinary para imágenes JPEG/PNG con subida firmada desde el backend.
- Foodie realiza las operaciones sociales y puede solicitar administración desde su perfil. Restaurant admin gestiona sus establecimientos. Moderador tiene funciones expresas de revisión. Admin sistema gobierna cuentas, aprueba la elevación y revoca las sesiones anteriores de la cuenta elevada. La aprobación de la cuenta y la del establecimiento son independientes. Visitantes solo consultan recursos públicos y visibles. [Matriz de autorización](AUTHORIZATION_MATRIX.md)
- El mapa conserva `flutter_map`, OpenStreetMap, `geolocator` y `latlong2`, con navegación externa por Google Maps y datos de restaurantes de la API. La sustitución tecnológica queda pendiente de aceptación académica para RF10. Google Sign-In sigue deshabilitado. FCM y WebSockets quedan en P1.14 y P1.13. La autenticación se mantiene en Spring Security/JWT.

## Desarrollo local

Usar Java 17 y el Gradle Wrapper en `backend/backend`. V3.3 se verificó con Flutter 3.41.9 y Dart 3.11.5. Antes de arrancar, crear un esquema de pruebas en una instancia MySQL local aislada con `utf8mb4` y `utf8mb4_unicode_ci`, y configurar `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD`, `APP_JWT_SECRET` y las demás variables aplicables. Habilitar Flyway para una base local nueva mediante `APP_FLYWAY_ENABLED=true`. El esquema histórico de 22 tablas incluye sentencias destructivas y se reserva como referencia o fixture desechable. [Configuración y variables](INFRASTRUCTURE_CONFIGURATION.md) · [Esquema original](../schema_foodies_db.sql)

Desde `backend/backend` en Windows:

```powershell
.\gradlew.bat bootRun
.\gradlew.bat test --no-daemon
```

Desde `mobile`, en otra terminal:

```powershell
flutter pub get
flutter test
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=8081 --dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1 --dart-define=ALLOW_LOCAL_HTTP=true
```

Autorizar explícitamente `http://127.0.0.1:8081` en el CORS del backend local. Para Android debug, usar `10.0.2.2` en emulador o `adb reverse` con loopback en equipo físico. Configurar HTTPS para producción. [Configuración por cliente](INFRASTRUCTURE_CONFIGURATION.md#clientes)

## DEMO-02: seguridad e integración base

| Requisito | Evidencia local | Pendiente |
|---|---|---|
| RF01 | Backend con registro, verificación, acceso por rol y aprobación administrativa separada de la aprobación del establecimiento. Chrome comprobó acceso de visitante, login Foodie y restauración tras recargar. | El propietario confirmó los accesos Web administrativos y Android Foodie en DEMO-02. Revalidar los cambios móviles de DEMO-03. |
| RF11 | Login y OTP comprueban identidad central. Login y recuperación se sincronizan por fila de cuenta. La regresión comprueba revocación, titularidad y rechazo de contraseñas anteriores. Flutter conserva la sesión ante fallos transitorios y descarta una sesión que `/auth/me` rechaza. | Confirmar los recorridos visuales. Las inconsistencias provocadas por escrituras SQL privilegiadas conservan su alcance de auditoría. |
| RF10 base | Chrome arrancó Flutter Web y el recorrido de visitante consultó el backend local. Android debug compila con la URL del mismo backend mediante el alias del emulador. MySQL 8.4.13 aplica V1–V6 y valida el esquema. | Android físico validado por el propietario en DEMO-02 mediante ADB reverse. La entrega real de correo y el almacenamiento externo requieren autorización. |

La regresión local registró 117 pruebas Java aprobadas, seis omitidas por configuración de laboratorios opcionales y 13 pruebas Flutter aprobadas. Flutter analyze informó 16 observaciones informativas. La guía de aceptación y las URL de loopback están en la [configuración de infraestructura](INFRASTRUCTURE_CONFIGURATION.md#validación-local-de-demo-02).

## DEMO-03 · Validación móvil

En el laboratorio sintético con MySQL 8.4.13 se descubrieron 124 pruebas Java. Aprobaron 118, se omitieron seis y no hubo fallos ni abortos. La ejecución incluye la rehabilitación de tres roles y la prueba de integración de comunidad. La instalación limpia usó utf8mb4_unicode_ci. Con la intercalación predeterminada utf8mb4_0900_ai_ci, un primer ensayo se detuvo en V5 por mezcla de intercalaciones. Se preservó el esquema fallido, sin reparar ni cambiar migraciones.

Flutter aprobó 17 pruebas y compiló Web release y APK debug con API de loopback. El análisis indicó 15 avisos informativos. El backend local devolvió 200 en salud, feed, catálogo, menú y promociones, 401 en favoritos anónimos y 200 en preflight desde el origen Web local. De nueve publicaciones públicas, siete pertenecían al restaurante y el promedio calculado fue 4,86. Siete publicaciones carecían de foto y dos tenían URL sintéticas. El menú y las promociones estaban vacíos. Estos datos no demuestran visualización de imágenes reales, una promoción poblada ni el recorrido completo del dispositivo.

Usar una cuenta Foodie sintética y el backend local actualizado. Mantener los proveedores de correo y multimedia simulados. Una build anterior del servidor puede devolver 403 o 404 en rutas nuevas. Consultar los [contratos](API_CONTRACTS.md) y la [matriz de autorización](AUTHORIZATION_MATRIX.md).

1. Entrar como visitante y abrir Restaurantes. Revisar una sola flecha, filtros, menú vacío, legibilidad de promociones y regreso sobre foto. No deben aparecer invitaciones a escribir o a dar me gusta.
2. Con una cuenta sintética cambiar la biografía, buscar por dirección y guardar un favorito. Reiniciar y comprobar el perfil, el favorito y el historial. Entrar como visitante y comprobar que no aparece el historial.
3. Crear un borrador en un restaurante del catálogo. Revisar la vista previa, publicar, corregir la nota y contrastar las reseñas y el promedio al recargar. Ocultar y volver a mostrar desde el perfil. Para fotos se requiere un proveedor de pruebas configurado.
4. Con una segunda cuenta sintética comprobar sugerencias, seguir, comentar, responder y reportar. Revisar la visibilidad del contenido oculto y los contadores al recargar. Desactivar solo una cuenta desechable destinada a ese ensayo.

### DEMO-03.1, DEMO-04 y DEMO-05 · Alcance local

La ampliación requiere la [migración V7](../backend/backend/src/main/resources/db/migration/V7__academic_workflows.sql) **solo en bases sintéticas**. El cliente nuevo no debe apuntar al servidor V6 de DEMO-02. El perfil de validación necesita base y tablas académicas con `utf8mb4_unicode_ci`. El bloqueo de V5 con una instalación predeterminada 0900 sigue documentado arriba. No adaptar V1–V6 ni reparar automáticamente una ejecución parcial.

Antes de la actualización se exportó el laboratorio aislado y se restauró su copia en un esquema independiente con 27 tablas, 31 triggers, seis versiones exitosas y las mismas 14 publicaciones. La actualización 6 → 7 y la instalación 0 → 7 dejaron 35 tablas, 45 FK y 36 triggers en ambas rutas. La repetición aplicó cero migraciones. Ante un fallo DDL, detener escrituras y volver al conjunto anterior de aplicación y copia restaurada en otro esquema. Preservar el esquema fallido. No trasladar esta autorización a Aiven.

El autor confirma la baja y deja de ver la publicación inmediatamente. El servicio conserva la fila restringida, revisiones y referencias por siete días. Un barrido horario vacía texto, valoración, comentarios, respuestas y asociaciones de fotos vencidas y deja identificadores para la integridad de reportes. No hay recuperación pública. Quedan por acordar quién puede recuperar durante la custodia y qué evidencia de moderación se debe retener. No se borra contenido de proveedores externos. Una URL de entrega compartida con anterioridad puede seguir siendo accesible.

La [matriz pública de DEMO-06.1](DEMO-06.1.md) resume 99 obligaciones funcionales, 14 casos de uso y 20 obligaciones no funcionales. El equipo conserva el manual y la matriz histórica en el expediente académico. P0 sigue abierto.

### Evidencia consolidada local del 16 de diciembre de 2026

- MySQL aislado `savorsync-demo03-qa-82a0c1b7`, sin red externa. El esquema restaurado `foodies_db_v34_recovered` conserva V6. Los seis checksums coinciden con los del esquema actualizado `foodies_db`. El checksum Flyway de V7 es `1103254964`. La instalación limpia `foodies_db_v34_clean` y la actualización tienen 35 tablas con intercalación `utf8mb4_unicode_ci`.
- Gradle sin red y JUnit con Spring Boot HTTP en puerto aleatorio. 127 descubiertas, 121 aprobadas, seis omitidas, cero fallos y cero abortos. Las omisiones no cuentan como aprobación. Las nuevas pruebas de [SessionMySqlTest](../backend/backend/src/test/java/co/edu/umb/foodies/backend/SessionMySqlTest.java) usan cuentas sintéticas y proveedores simulados.
- La copia temporal se comprueba a los seis y ocho días mediante reloj de prueba. La consulta posterior encontró dos filas purgadas sin texto. El historial de menú registró altas, cambio y baja. El historial de PQRS contiene los cuatro estados. Se encontró un PDF programado de 995 bytes con firma PDF. Se verificó por HTTP la estructura del resumen PDF y se analizaron las cinco partes XML de la hoja XLSX.
- Flutter aprobó 22 pruebas, incluidas las de [contratos y caché](../mobile/test/demo_workflows_test.dart). Análisis final con doce diagnósticos informativos, sin errores ni advertencias. Compilaron Flutter Web release y APK debug para `http://127.0.0.1:8080/api/v1` con HTTP de desarrollo limitado a loopback.
- Para reproducir desde `backend/backend` en el mismo laboratorio sintético, usar `gradlew.bat --offline --no-daemon -I src/test/sh/demo4.init.gradle stageV36D3ARunner`, luego `.\src\test\sh\Invoke-AcademicLab.ps1 -Mode Probe` y `.\src\test\sh\Invoke-AcademicLab.ps1 -Mode Suite`. El probe aplica migraciones pendientes únicamente en los dos esquemas sintéticos previstos. Exige copia restaurada previa al pasar de V6. La suite genera fixtures y adelanta el corte de purga en la base de prueba. No usar frente a datos reales ni laboratorios de restauración.
#### Aceptación interactiva V7 · 16 de diciembre de 2026

El entorno anterior usa el esquema sintético `foodies_demo05_local` con V7 y checksum 1103254964. El servidor anterior de DEMO-06 usa el perfil `test`, Hibernate validate y la copia `foodies_demo06_upgrade` con [V8](../backend/backend/src/main/resources/db/migration/V8__notification_delivery.sql), checksum -23876988. La [Web de desarrollo](http://127.0.0.1:8081) y el APK debug usan `http://127.0.0.1:8080/api/v1`. No exponer estos puertos fuera de loopback. El servidor anterior sigue detenido y conservado. Para volver a V6, liberar primero el puente local de 8080, recuperar el servidor anterior con su propia base y usar clientes compatibles con V6. No revertir V7 sobre esta base.

- El control HTTP comprobó salud UP, acceso de cinco cuentas sintéticas, logout y 401 al reutilizar sesión, 403 por rol, preflight permitido para 8081 y denegado para el origen de control. Los proveedores externos no participan.
- Chrome con Playwright reprodujo siete excepciones de carga remota de tipografía. La Web en loopback usa el tema local de Flutter en el arranque y los estilos compartidos. Se mantuvo el bloqueo de tráfico externo. El análisis de los tres archivos no encontró incidencias y pasaron las tres pruebas de `widget_test.dart`. Se recompiló solo Web con recursos locales, sin descarga de dependencias. En el primer control posterior, dos esperas fallaron antes de estabilizarse la vista. Al esperar las tarjetas y estados correspondientes se acreditaron los tres perfiles sin excepciones JavaScript. La política local aún bloquea recursos de Google y teselas de OpenStreetMap. El mapa externo no queda validado.
- El titular cambió disponibilidad de un plato (PUT 200, cinco de seis disponibles tras recarga), creó Merienda local (POST 201) y confirmó una reserva (PUT 200). El filtro mostró dos tarjetas completadas de ocho reservas. Moderación registró una advertencia con nota y gestionó una PQRS hasta resuelta. La cuenta de sistema vio la gestión de moderadores y abrió el alta sin enviar el formulario. Las consultas posteriores en MySQL confirmaron los cambios.
- BI de Café Cacao. Al pasar del intervalo de 30 días al 1–14 de diciembre se obtuvieron 14 días y 155 visitas, frente a 156 del 17–30 de noviembre. Se contrastó la suma en MySQL. Las descargas de la interfaz coincidieron con los siete indicadores en ambos periodos. Se comprobaron referencias, longitud y contenido del PDF, además de CRC, cinco XML y celdas del XLSX. Los archivos locales de la última lectura están en `backend/backend/build/accept-v7/`, como `report-f7d9a5fb9f7d.pdf` (997 bytes) y `report-bc599416668b.xlsx` (1609 bytes). Son evidencias temporales de la compilación, sin incorporación a Git.

#### Tres recorridos pendientes en el dispositivo

1. Con los dos Foodies, comprobar solicitud privada, aceptación, consulta y pérdida de acceso tras dejar de seguir. Revisar el historial de la publicación propia.
2. Como visitante, abrir el feed, perder la conexión, comprobar identificación y caducidad de la copia pública y reconectar. Revisar la denegación de permiso de ubicación sin depender de teselas externas.
3. En Android con el servidor V7, cotejar la carta y promoción de Café Cacao, estado de reserva y la respuesta del caso de Lima con lo ya registrado en Web. Se espera lectura tras recargar. No se ha acreditado sincronización en vivo.

#### DEMO-06.1 · continuidad del 21 de diciembre de 2026

La [Web local](http://127.0.0.1:8081) usa la [API de aceptación](http://127.0.0.1:8080/actuator/health), esquema sintético `foodies_demo061_upgrade` en MySQL 8.4.13 y [V9](../backend/backend/src/main/resources/db/migration/V9__promotion_retirement.sql) con checksum -1062864738. El original sigue en V8. Consultar [aislamiento y recuperación](INFRASTRUCTURE_CONFIGURATION.md) antes de cambiar de servidor.

- **MOB-15.** En Perfil → Reservas, el cliente puede cancelar las propias pendientes y confirmadas antes de su hora de inicio en Bogotá. Se confirma la acción, se conserva el historial y se avisa a la contraparte. El ticket consulta el estado y solo muestra el QR para confirmadas futuras. El calendario suma personas en pendientes y confirmadas. No existe aún un denominador de aforo.
- **WEB-17 y WEB-19.** En Operación del establecimiento, el formulario valida importe y fechas. El HTTP 400 inicial carece de evidencia para atribuirlo a un campo concreto. Las promociones desactivadas tienen una ventana de 24 horas para reactivar si siguen vigentes o retirar con confirmación. La hora del servidor determina el vencimiento. Las bajas antiguas sin fecha no caducan automáticamente.
- **MOB-13 y MOB-14.** Perfil → Configuración agrupa privacidad y solicitudes, preferencias persistentes, soporte y salida. La visibilidad sigue en Editar perfil. PQRS conserva el radicado y el orden del historial.
- **WEB-15, WEB-16 y WEB-18.** Se mantienen las cinco variantes Roboto y los mínimos de los botones de PQRS. La aplicación incluye la [licencia de Roboto](../mobile/assets/fonts/LICENSE-Roboto.txt). Se retiró el plugin de Google Sign-In sin consumidores, se reemplazaron símbolos decorativos y el arranque Web de loopback limita fuentes de reserva al origen local. No se garantiza cobertura tipográfica de todos los caracteres introducidos por terceros. La CSP no cambia.

Compilación local con `--no-pub --target lib/main.dart --dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1 --dart-define=ALLOW_LOCAL_HTTP=true --dart-define=LOCAL_DEMO=true`. Usar `flutter build web --release --no-web-resources-cdn` o `flutter build apk --debug` con esas opciones. Restringir el APK a pruebas, sin distribuir la variante especial de automatización. El historial de resultados previos se conserva debajo.

##### Evidencia del corte DEMO-06.1

- Gradle offline compiló las clases y el lanzador. JUnit en laboratorio aislado encontró 134 pruebas, con 134 aprobadas, 0 fallidas, 0 omitidas y 0 abortadas. Incluye `bookingCancellationIsOwnedTerminalAndSerialized` y `promotionCutoffIsPersistentOwnedAndBoundToTheDeactivation`. La ventana de 24 horas se probó con reloj controlado e instancias nuevas del servicio sobre datos persistidos. La reinicialización del backend confirmó reejecución de Flyway sin cambios.
- En MySQL 8.4.13 se comprobaron 9 migraciones sobre esquema limpio y 1 sobre copia V8. Las 8 entradas previas conservaron checksum y fecha de instalación. La copia mantiene 38 tablas, 52 FK, 41 triggers y las cinco promociones sin fecha inferida. El primer arranque carecía de clave de laboratorio y se corrigió en el lanzador aislado. Health UP, perfil test y Hibernate validate.
- Flutter obtuvo 30 de 30 y luego 6 de 6 en la repetición focalizada, sin sumar esa repetición al total. El análisis final de lib y test devolvió 0, con 10 avisos informativos. Chrome local registró login, pase de sincronización y panel 200, cinco Roboto, cero solicitudes externas de fuentes observadas, cero errores JS y cero POST al guardar una promoción incompleta.
- Web release en `mobile/build/web`. SHA-256 de main.dart.js `99739C6CB80DA59156BB7C13CE50381DF52AC2725542AE4A58E031A828F34E7C`. APK estándar en `mobile/build/app/outputs/flutter-apk/app-debug.apk`, 181338025 bytes, SHA-256 `9312D19226638D9F31830AF8EF5DAA94109E24D7032DCEF323AA7D79E802AA49`. No instalado en dispositivo. Los APK de archivo demo06-standard y demo06-ui no son esta entrega.
- Aceptación pendiente en tres recorridos. Primero, cancelar una reserva confirmada entre Android y Web, comprobar aviso, QR y franja. Segundo, crear, desactivar, reactivar y retirar una promoción desde el panel con el cliente abierto. Tercero, verificar configuración, soporte, copia de radicado e historial hasta cierre. Siguen pendientes el aforo, los canales externos y las obligaciones académicas parciales de la matriz. No se autoriza la publicación.

#### DEMO-06 · aceptación local sin conectar proveedores

En Android, la campana muestra avisos y solicitudes pendientes. Perfil → Configuración incluye Soporte / PQRS y Editar perfil permite cambiar la privacidad. En Preferencias de avisos se guardan canales y silencio por tipo. El correo de seguridad no se puede desactivar con esas preferencias. Las aplicaciones autenticadas recuperan datos autorizados por REST al recibir señales de cambio. El visitante solo usa consultas públicas. La caché pública expira en una hora. No se puede revocar una copia ya descargada mientras el dispositivo sigue sin conexión.

El 17 de diciembre de 2026 se validaron en MySQL 8.4.13 una instalación limpia y una copia de V7 con utf8mb4_unicode_ci. Quedaron 38 tablas, 52 FK y 41 triggers por esquema. Ambas reejecuciones aplicaron cero migraciones. Se conservaron las siete entradas originales. Un ensayo con utf8mb4_0900_ai_ci falló en V5 con 1267. No usar esa configuración para instalar desde cero. La entrega real y la publicación siguen sin autorizar. Consultar [configuración y recuperación](INFRASTRUCTURE_CONFIGURATION.md), [contratos](API_CONTRACTS.md) y [matriz](DEMO-06.1.md).

#### Configuraciones externas pendientes

| Área | Intervención reservada al propietario | Implementación y prueba posteriores a la autorización |
|---|---|---|
| Correo | Confirmar remitente, buzón propio y secretos de prueba en canal privado para `BREVO_API_KEY`, `BREVO_SENDER_EMAIL` y `BREVO_SENDER_NAME`. | Mantener envío tras confirmar la transacción. Usar perfil de integración separado del laboratorio. Distinguir aceptación del proveedor, llegada del OTP, consumo único y rechazo de reutilización. |
| Medios | Confirmar revocación de la clave expuesta, permisos restringidos en foodies y custodia de `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` y `CLOUDINARY_API_SECRET`. | Con `CLOUDINARY_ASSET_FOLDER=foodies`, verificar carga firmada sintética, propiedad, compensación, retención y eliminación únicamente de archivos propios sin referencias. Nunca usar carga unsigned desde Flutter. |
| FCM | Cotejar registro Android `co.edu.umb.savorsync`, aplicación Web, configuración pública VAPID y acceso mínimo del servidor a HTTP v1. Aprobar dependencias y dispositivos receptores. | Falta SDK y registro de tokens. Android declara POST_NOTIFICATIONS, se requiere validar permiso de ejecución. Preparar trabajador Web de mensajería sobre origen seguro, renovación, baja al salir y pruebas en primer y segundo plano. Sin sustituir JWT. |
| Bandeja y sincronización | Confirmar canales, preferencias y orígenes permitidos. Aprobar infraestructura adicional solo si se demuestra imprescindible. | Alinear primero NotificationService con el prefijo /api/v1 y GET /notifications, PUT /notifications/{id}/read y DELETE /notifications/{id}. Corregir el /api extra, errores silenciados y acciones masivas inexistentes. La emisión por clientes no debe suplantar al servidor. Separar avisos de moderación etiquetados como PQRS. La lectura actual emite una sola lista. Diseñar canal autenticado por titular, con reconexión, reconciliación REST, deduplicación y revocación. Comprobar reserva, publicación privada y PQRS en dos clientes, incluido un tercero sin permiso. |

Mantener `API_BASE_URL` explícita y `APP_CORS_ALLOWED_ORIGINS` limitado a orígenes exactos. Solo el desarrollo local puede usar `ALLOW_LOCAL_HTTP=true`. Para una prueba remota autorizada usar HTTPS y WSS y validar también el origen del canal en el servidor. No se ha habilitado ningún canal externo.

## Trazabilidad académica

La tabla indica avances y validaciones pendientes del alcance académico. Las referencias a P1 identifican trabajo futuro.

| ID | Capacidad y alcance | Evidencia o trabajo restante |
|---|---|---|
| RF01 | Perfil público o privado, elegibilidad y sesiones | Preferencia persistente. El perfil ajeno sin aprobación se reduce a identificador y alias. La entrega OTP externa sigue pendiente. |
| RF02 | 500 caracteres, cinco fotos, nota 1–5, borrador, vista previa, edición 24 h | Versiones anteriores de autor y baja inmediata. Purga del contenido local al vencer. Pendientes medios remotos y política de custodia. |
| RF03 | Feed de 20, filtros, orden, cercanía y acceso sin red | Prioridad de seguimiento, favoritos y proximidad opcional. Caché de primera página anónima durante una hora, sin garantía offline de fotos ni revocación instantánea de una copia desconectada. Probar permisos en equipo físico. |
| RF04 | Likes, comentarios de 200 caracteres, dos respuestas anidadas, solicitudes, sugerencias y reportes | Solicitudes por par y resolución del titular, autorización de contenido y comentarios en servidor. Push pendiente. |
| RF05 | Alta, aprobación, edición, portada, galería, carta, precios, disponibilidad, horarios, promociones y reservas | Rutas por titular, historial de carta, calendario de personas por estado y hora, reserva completada y respuesta a reseña. Sin capacidad declarada no hay porcentaje de aforo. Carta, oferta y reservas comprobadas en Chrome. Pendiente contraste en Android. |
| RF06 | Personal de plataforma, aprobación, moderación y sanciones | Edición de nombre y estado del moderador por sistema. Cola, notas, historial, aviso y suspensión de usuarios. Señal de repetición sobre comentarios reportados. Sin nuevos roles de restaurante. |
| RF07 | Métricas, periodos, gráfico, informes y programación | Exportación PDF y XLSX, generación periódica PDF interna. Sin segmentación demográfica por ausencia de datos y consentimiento. Descargas y cifras validadas en Chrome. Pendientes comparativa entre locales y entrega programada. |
| RF08 | Centro de notificaciones, filtros y canales | Bandeja parcial. Quedan contrato Flutter, filtros y push. P1.8, P1.14. |
| RF09 | Radicación, titularidad, asignación, cambios y respuestas | UUID como radicado. Autoasignación al pasar a gestión, respuesta obligatoria al resolver, cierre e historial por cliente. Notificación interna y entrega externa pendiente. |
| RF10 | Mapas, imágenes, correo, push, WebSockets y analítica | Cloudinary y Brevo probados con simulación en la app. Quedan la validación externa, aceptación del mapa alternativo y las demás integraciones. La referencia a sincronización de UC-07 corresponde a RF10. P1.12–P1.14, P1.17. |
| RF11 | BCrypt, JWT, roles, verificación y sesiones | Verificado en pruebas locales de backend, con cobertura representativa de autorización. P0.2, P0.3, P1.11. |

### Requisitos no funcionales

| ID | Descripción | Estado Actual |
|---|---|---|
| RNF-PERF | Rendimiento y velocidad de carga (<2s) | Pendiente de pruebas |
| RNF-USA | Usabilidad y roles (accesibilidad, responsive) | Pendiente |
| RNF-SEC | Seguridad (JWT, CORS, permisos) | Validación local P0.3/P0.6, comprobaciones de producción pendientes |
| RNF-CONF | Confiabilidad (resiliencia, manejo de errores) | Pendiente |
| RNF-MANT | Mantenibilidad (pruebas automatizadas, DTOs) | En progreso |
| RNF-PORT | Portabilidad (Android, Web) | Builds verificados, recorrido integral y firma pendientes |
| RNF-LEGAL| Requisitos legales (consentimiento, privacidad) | Pendiente (P1.18) |

Para los detalles originales de requisitos y casos de uso, consultar el plan maestro fijado en el [historial](../VERSIONES_DEL_PROYECTO.md#archivo-de-documentos).

## Hallazgos y validaciones pendientes

| Área | Evidencia vigente y trabajo pendiente |
|---|---|
| P0.1 Credenciales | Custodia por entorno documentada. El propietario debe completar las rotaciones y retirar la clave Root de Cloudinary. |
| P0.2 Sesiones | Verificadas localmente con MySQL, incluida revocación por cambio de rol. Queda el recorrido en entornos desplegados. |
| P0.3 Autorización | Denegación por defecto y cobertura representativa. Quedan los casos marcados como inspección en la matriz, el cotejo académico y la navegación por rol en dispositivos. |
| P0.4 Identidad | Flujos OTP y alta de primer administrador probados con proveedor simulado. Quedan la provisión con identidad real y la verificación individual de empleados existentes. |
| P0.5 Migración | El propietario reportó V1–V6, integridad y TLS JDBC verificados en Aiven MySQL 8.4.11. El destino definitivo es `savorsync_v34_validation`, con `savorsync_v34_backend` como cuenta de aplicación. `defaultdb`, su respaldo y la cuenta `savorsync_backend` permanecen separados como histórico. El corte definitivo requiere aprobación. |
| P0.6 Infraestructura y plataformas | Docker, health y builds locales verificados. El propietario reportó TLS JDBC y aislamiento de usuarios en Aiven. Queda confirmar en Render la URL con puerto `28223`, la cuenta definitiva, su secreto, la CA y la retirada de variables heredadas incompatibles, además de proxy, cuotas, promoción y recorrido en Vercel. El corredor Flutter en Chrome agotó el tiempo aunque la prueba de arranque local pasó. Faltan Android en dispositivo y firma release. |
| P0.7 Recuperación | Límites, concurrencia y rechazo verificados localmente con correo simulado. Queda probar entrega desde Spring mediante Brevo. |
| P0.8 Archivos | Titularidad, firma, parámetros y compensación probados localmente. Queda probar cargas desde Spring con la clave restringida y retirar el preset legado considerando clientes antiguos. |

El propietario ya reportó comprobaciones independientes de TLS con el cliente MySQL, entrega Brevo y permisos acotados de Cloudinary. Antes del corte, queda aprobar y validar una remediación de las dependencias del runtime. Siguen pendientes la configuración efectiva de Render, el recorrido de la Preview de Vercel con el API_BASE_URL y CORS definitivos, y la promoción manual. [Procedimiento de corte y reversión](PRODUCTION_DEPLOYMENT_RUNBOOK.md)

Además de P0, quedan pendientes el CRUD de restaurantes y menú, las reglas de disponibilidad y estado de reservas, los comentarios y sus contadores, la persistencia de favoritos e indicadores, el cotejo entre DTO y consumidores de notificaciones/PQRS y las pruebas de rendimiento, accesibilidad y consentimiento. Los hallazgos originales y sus estados a la fecha de cada auditoría se preservan en el [archivo histórico](../VERSIONES_DEL_PROYECTO.md#archivo-de-documentos).

## Modelo relacional y política de eliminación

El [SQL académico](../schema_foodies_db.sql) y V1 conservan las 22 tablas y los 32 vínculos originales de referencia. El esquema efectivo aplica V2–V6 y mantiene cuatro tablas adicionales más el historial Flyway. V6 sustituye la FK de comentarios por una FK compuesta y agrega tres FK de reportes, para un total de 35. `ddl-auto=validate` valida el mapeo del backend. El arranque normal conserva Flyway desactivado en producción.

| Principal | Dependencias y cardinalidad | Política de V3.4 |
|---|---|---|
| Cliente | 1:N a restaurantes, publicaciones, comentarios, reservas, PQRS, reportes, notificaciones, imágenes y sesiones. Seguidores, likes y favoritos son filas de asociación explícitas. | Baja lógica y revocación de sesiones. Los locales activos del titular pasan a suspendidos. Se conservan identidad, referencias e historial. |
| Empleado | 1:N a aprobaciones de locales, PQRS, acciones de moderación, notificaciones y sesiones. | Baja lógica con revocación de sesiones al cambiar a inactivo. Se conservan aprobaciones y acciones. |
| Restaurante | Un propietario con rol Restaurant Admin por restaurante. Cada propietario puede tener 0:N. Aprobación por un empleado independiente. Dependencias 1:N a menú, horarios, promociones, reservas, reseñas, imágenes, favoritos, reportes y analíticas. | DELETE desactiva y oculta el local. Conserva dependencias. Impide nuevas reservas y edición del local y menú desactivados. El titular conserva acceso al historial de reservas. Sin transferencia de propietario. |
| Publicación | 1:N a comentarios, likes, imágenes y reportes; referencia opcional a restaurante. | DELETE lógico por autor, invisibilidad incluso para el propio autor y conservación de relaciones. La imagen sigue referenciada. |
| Comentario | 0:1 padre y 0:N respuestas, 1:N reportes. El padre y la respuesta comparten publicación. | Conservación u ocultamiento. La respuesta nueva exige un padre activo. V6 rechaza autoparentesco, ciclos existentes, reparentado y FK entre publicaciones distintas. |
| Asociaciones | Seguidores, likes y favoritos con claves únicas por par. Horarios únicos por restaurante y día. | Seguir es idempotente. Quitar una relación elimina su fila. El catálogo Flutter mantiene favoritos locales y no añade servicio de sincronización. |
| Registros operativos | Reservas, PQRS, reportes, acciones de moderación y analíticas. Menú, horarios y promociones dependen de su local. | Conservar historial. El menú existente admite eliminación física del plato con titularidad y local habilitado. Los flujos de mantenimiento de horarios y promociones siguen en el alcance pendiente. |
| Identidad, medios y sesiones | Registro tipado de clientes y empleados, OTP por identidad y propósito, dueño y destino de archivos. | Registro de identidad y cuenta en la misma transacción, desafíos activos ligados al registro y sesiones emitidas solo para cuentas verificadas y activas. El servidor verifica el destino de cada asociación de archivo. Conserva compensación de uploads fallidos. |

Las escrituras de seguimiento, likes, comentarios y reservas serializan las operaciones que comparten cuenta, publicación o restaurante. La fila y la notificación interna se confirman juntas. Los expirados y medios huérfanos se tratan mediante los procedimientos de mantenimiento ya documentados. P1.18 conserva la definición de retención y purgas.

## Referencias técnicas

- [Contratos REST](API_CONTRACTS.md) y [matriz de autorización y pruebas](AUTHORIZATION_MATRIX.md).
- [Compatibilidad del esquema parcial de Aiven](AIVEN_SCHEMA_COMPATIBILITY.md) y [procedimiento de migración, respaldo y recuperación](PRODUCTION_MIGRATION_RUNBOOK.md).
- [Configuración de infraestructura](INFRASTRUCTURE_CONFIGURATION.md) y [procedimiento de despliegue y reversión](PRODUCTION_DEPLOYMENT_RUNBOOK.md).

## Mantenimiento de la documentación

En cada iteración, actualizar este README con el estado técnico, funcional y académico vigente, y registrar en [VERSIONES_DEL_PROYECTO.md](../VERSIONES_DEL_PROYECTO.md) la fecha, el commit o rango de referencia, los cambios, las decisiones, los resultados y las validaciones pendientes. Actualizar los contratos, permisos y procedimientos en su ubicación canónica de `docs/`. Evitar crear informes paralelos o duplicar contenido. Mantener únicamente los dos Markdown principales en la raíz, enlazar versiones anteriores mediante commits de Git y comprobar los enlaces antes del commit.
