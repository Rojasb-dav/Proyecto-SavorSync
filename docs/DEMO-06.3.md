# SavorSync · DEMO-06.3

**Aceptación local condicionada. P0 abierto. Publicación y producción en NO-GO.** Esta revisión parte de la copia de trabajo DEMO-06.2 sobre 5159655. La evidencia histórica se conserva en [DEMO-06.1](DEMO-06.1.md) y [DEMO-06.2](DEMO-06.2.md). Las 25 comprobaciones de aceptación comunicadas por el propietario preceden a este cambio. La interfaz nueva requiere su propia aceptación.

## Evidencia de esta intervención

| Comprobación | Resultado |
|---|---|
| Respaldo | 73 archivos de la copia de trabajo verificados por SHA-256. Copia de la base sintética V10 restaurada antes de migrar, con recuentos por tabla y diez entradas de historial. |
| Flyway | MySQL 8.4.13, instalación vacía hasta V11 y actualización V10 → V11. Segunda ejecución sin pendientes en ambas. Hibernate validate y perfil test. 44 tablas, 67 FK y 41 triggers en la copia de aceptación. Pruebas de integridad con motores 8.0 y 8.4 en la suite. |
| V11 | `V11__account_and_venue_decisions.sql` · checksum −1944668183 · SHA-256 `E2139C0666B383FD6E50334F4266F5EEEF3AF363736A60C0F51A0CE4ED1187EE`. V1–V10 sin cambios. Ver [infraestructura](INFRASTRUCTURE_CONFIGURATION.md). |
| Java | Primera ejecución con 141 descubiertas, 139 aprobadas y dos aserciones que aún contaban V4→V10 y V5→V10. Se ajustó el número exacto de pasos a siete y seis. Se añadieron tres pruebas. Regresión completa en esquemas nuevos con 144 descubiertas, 144 ejecutadas y aprobadas, cero fallidas, omitidas o abortadas. No se suman repeticiones. |
| Flutter | 43 aprobadas, cero fallos u omisiones reportados. Análisis en lib y test con código 0, 59 diagnósticos informativos tras eliminar tres conversiones redundantes. |
| HTTP local | Cuatro perfiles de laboratorio con login y logout. Se consultaron estadísticas, datos institucionales, sanciones, establecimientos y aceptación. Dos grupos demográficos visibles, ninguno inferior a cinco. |
| Archivos | ReportFilesTest comprueba texto español, notas largas, referencias de página, XML, ausencia de fórmulas y periodos vacíos. En HTTP, PDF multipágina de 30 726 bytes y XLSX de 6 881 bytes, siete hojas analizadas con filtros y sin fórmulas. No acredita apariencia en un lector específico. |

El recorrido HTTP local adicional obtuvo registro 202, verificación 200, reutilización del mismo OTP 400, acceso institucional con Foodie 403 y logout 200. El flujo de restaurante obtuvo alta 201, rechazo sin motivo 400, devolución motivada 200, reenvío 200, aprobación 200, aprobación repetida 409, suspensión 200 y reactivación 200. Son pruebas sintéticas sobre la copia aislada.

La creación de otro moderador de laboratorio devolvió 201 y el reenvío inmediato de verificación devolvió 429. Se dejó esa alta pendiente. El ensayo independiente con el moderador sintético verificado confirmó edición sin cambio de cargo, rechazo de cierre de sesión ajena (404), cierre propio (200), sesión revocada (401), contraseña actual incorrecta (403), cambio correcto (200) y rechazo de la credencial de sesión anterior (401). El nombre y la contraseña de la cuenta de ensayo se repusieron por el flujo normal.

## Artefactos del laboratorio

Ambas compilaciones usaron `lib/main.dart`, API de loopback y modo de demostración. No se instaló el APK. El servidor local devolvió 200 y política CSP en documento, bootstrap, script principal y CanvasKit. Esta prueba de recursos no sustituye la inspección visual.

| Archivo | Bytes | SHA-256 |
|---|---:|---|
| `mobile/build/app/outputs/flutter-apk/app-debug.apk` | 181416300 | `AABD39CC96A0EC49E4513F1FEDEEAB1DDEA29C7F8607BAEB6C0D78426B94543A` |
| `mobile/build/web/main.dart.js` | 3763998 | `A40AD88A11853403208BC163F38EFC40FD01150B8BD8B14092315E31A4FBEF3C` |

## Incidencias y límites

| Identificadores | Implementación y verificación pendiente |
|---|---|
| UX-11–16 y DOC-01 | Analítica opcional distingue vigencia de autorización de cambios. Confirmación de revocación, espacios y secciones de términos. Se consulta la aceptación propia sin atribuirla a cuentas anteriores. Se elimina la fila opcional al revocar. El umbral se recalcula para consultas futuras, no se pueden retirar copias descargadas. Fecha formal de vigencia y revisión jurídica pendientes. |
| Registro y sesiones | Versión obsoleta rechazada, aceptación consultable y buzón sintético efímero. Se conservan Android Keystore, comprobación de escritura antes de retirar preferencias antiguas y almacenamiento Web por pestaña accesible a JavaScript. La clave local de firma de sesiones se genera al arrancar el laboratorio. Un reinicio puede invalidar tokens previos. No hay evidencia suficiente para atribuir la pérdida observada durante la actualización de Android a una causa concreta. |
| UX-17–21, NOT-01 | Equipo con estado vacío, historial con responsable, cargo, permiso y fecha de negocio. Avisos internos para invitación, decisión, cambios y baja. Historial anterior sin datos nuevos conserva sus vacíos. Tarjetas en perfil con y sin fotografía. Falta comprobar visualmente el panel y la campana en ambos clientes. |
| RES-01, UX-22–28 | El aforo ya rechazaba la solicitud. El error se mostraba fuera del formulario. Ahora se presenta dentro e incluye los cupos si se conocen. Estados visuales, orden de reservas, copia manual, tamaño del QR, área segura y tarjetas compactas. SessionMySqlTest cubre carrera de ingreso, permisos y límites con reloj controlado. La ventana de −30 a +30 minutos, sin el extremo final, sigue pendiente de ratificación. |
| UX-29–36 | Selección de periodos en español, indicadores seleccionables, tendencia por día con actividad, variación absoluta y relativa sin dividir por cero, cita por estado, grupos anónimos y segmentos. La ocupación por hora sigue en el panel de aforo. No se interpreta como ocupación real sin ingreso. |
| REP-01–07 y REP-14–20 | PDF con tablas, barras, encabezados y páginas. XLSX con secciones, filtros y tipos numéricos. Seis hojas comerciales más Demografía cuando procede. Moderación incluye resumen y actuaciones con referencias de contenido y notas internas. No divulgar dichos informes. Comprobar saltos de página y nombres largos en lectores reales. |
| REP-08–13 | Se conserva el contenido al actualizar, con frecuencia, confirmación y próximo corte. El servidor usaba la zona predeterminada de la JVM. Se aplica America/Bogota al cálculo civil. En las pruebas se repite generación, se cambia frecuencia, se verifica el paso de enero a febrero bisiesto y se desactiva. Falta entrega externa y observación prolongada de recurrencia. |
| UX-37–52, MOD-01–04, NOT-02 | Indicadores, colas, confirmación justificada, escalamiento a administración, historial y filtro de avisos. Levantamiento con rol, exclusión mutua, cierre de sanción e historial. Las cuentas anteriores sin atribución segura requieren revisión. La rehabilitación no restaura sesiones. Verificar visualmente acciones, textos y posibles avisos heredados. |
| MOD-05–07 y UX-53–60 | Aprobaciones repetidas devuelven conflicto. Propietario y filtros identificables, decisiones justificadas, retiro explícito y respaldo visual ante falta de portada. Se conserva historial. La suspensión oculta el local y bloquea nuevas reservas. No cancela citas ni elimina promociones o membresías. Revisar comunicación a titulares de citas, efectos sobre permisos de equipo y tratamiento del expediente legal. |
| UX-61–63 y PERF-01–03 | Perfil institucional con cargo legible, actuaciones, reportes y PQRS asignadas, edición de nombre, cambio de contraseña con revocación y cierre de otras sesiones propias. La prueba HTTP acreditó lectura, escritura, cierre propio, rechazo cruzado y revocación por cambio de contraseña. Falta aceptación visual y entre dispositivos. |
| DATA-01–02 | Semilla privada transaccional en la copia local. Dos ejecuciones con 14 identidades nuevas y seis locales, sin duplicación. Incluye tres propietarios comparables, grupos por encima y debajo del umbral, dos solicitudes, visitas, reservas, publicaciones, ofertas, equipo, PQRS y moderación. No forma parte de Flyway. |

## Guía de aceptación

Usar exclusivamente la copia local V11. Las cuentas y el buzón se consultan en la guía privada del laboratorio. No copiar credenciales a incidencias, capturas o documentación. API en `127.0.0.1:8080/api/v1` y Web en `127.0.0.1:8081`. El APK debug requiere el canal local que ya utilizaba el propietario. No habilitar HTTP fuera del entorno de prueba.

1. **Foodie**. Registrar una identidad de prueba, verificar el código privado, consultar constancia, cambiar consentimiento, revocarlo y volver a entrar. Revisar perfil sin fotografía, etiquetas y recuperación de sesión.
2. **Reservas y equipo**. Solicitar más cupos de los disponibles y ajustar la cantidad sin cerrar el formulario. Consultar orden, copiar el código, validar solo una vez dentro de la ventana y revisar aviso de equipo. Comprobar recepción frente a agenda.
3. **Gobierno y moderación**. Usar las dos solicitudes sintéticas, aprobar una y devolver otra. Consultar la nota interna como administrador, levantar la sanción de la cuenta sintética y verificar que el moderador no puede hacerlo. Revisar campana e historial de decisiones.
4. **Inteligencia de negocios**. En el restaurante sintético principal, alternar periodos, comparar con los otros propietarios y revisar segmentos. Descargar ambos formatos, cotejar tendencias y comprobar la próxima fecha de programación. Repetir solo la descarga con filtros de moderación.
5. **Funcionario**. Con cuenta institucional exclusiva de pruebas, renombrar, cerrar una segunda sesión propia y cambiar contraseña al final. Verificar que los permisos se conservan y las sesiones anteriores dejan de funcionar.

## Integraciones y decisiones

- El laboratorio HTTP carece de salida a proveedores. Las pruebas de servicio no acreditan entrega de mensajes ni almacenamiento externo. Primero verificar con el propietario las revocaciones históricas, custodia de claves y las políticas de privacidad y conservación.
- Brevo necesita remitente validado y credencial de servidor inyectada en privado. Cloudinary requiere clave restringida nueva, revocación comprobada de la expuesta y política de activos. Firebase requiere registro autorizado, configuración Android, permisos, credenciales de servidor y decisión sobre Web. No activar Firebase Auth.
- WebSocket sigue autenticado con recuperación REST. Verificar dos clientes con avisos nuevos. Para mapas quedan permisos, GPS, desconexión y uso autorizado de teselas. La distribución requiere firma propia distinta de debug.
- Mantener pendientes las equivalencias Flutter Web frente a React, Spring Security frente a Firebase Auth, Flutter Map frente a Google Maps y portabilidad iOS. No iniciar despliegue por obtener una compilación.

## Trazabilidad

Las filas que indican historia conservan la evidencia de la versión anterior sin atribuirle una nueva ejecución. RF07.03 vuelve a IMPLEMENTED_UNVERIFIED por sustitución del selector. Recuento RF de 06.2 a 06.3 en esta matriz conservadora con VERIFIED 4 → 3, IMPLEMENTED_UNVERIFIED 43 → 44, PARTIAL 46, BLOCKED 3, SCOPE_DECISION_REQUIRED 3 y sin filas MISSING ni MOCK_ONLY. La ausencia de una clasificación no implica cierre de las partes faltantes.

| Obligación | 06.2 | 06.3 | Componentes | Evidencia y pendiente |
|---|---|---|---|---|
| RF01.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AuthService / auth_service | AuthController y registro exigen DEMO-2026-01. El propietario alcanzó la pantalla de OTP. Falta aceptación completa con un buzón controlado. |
| RF01.02 | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | AuthService / auth_service | Histórico 06.2 · Se conserva el rol solicitado y se exige aprobación. Ratificar la secuencia ante la redacción del manual y separar aprobación del local. |
| RF01.03 | PARTIAL | PARTIAL | AuthService / auth_service | Desafíos reales con transporte local de memoria para dominios sintéticos. Falta demostrar la recepción externa, reenvío y activación física. |
| RF01.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AuthService / auth_service | El propietario confirmó login y reapertura. Acceso HTTP en la copia V11 con cuatro tipos de cuenta. Verificar recuperación ante expiración. |
| RF01.05 | PARTIAL | PARTIAL | AuthService / auth_service | Histórico 06.2 · Edición de perfil aceptada en Android. Pendiente foto propia servida tras recargar y privacidad de datos en terceros. |
| RF01.06 | PARTIAL | PARTIAL | AuthService / auth_service | Histórico 06.2 · Restablecimiento con proveedor simulado y revocación en SessionMySqlTest. Falta recepción y recorrido de interfaz completo. |
| RF01.07 | PARTIAL | PARTIAL | AuthService / auth_service | Histórico 06.2 · Desactivación y rechazo de la sesión en HTTP. Falta validar rehabilitación completa y el estado que ve el usuario. |
| RF01.08 | VERIFIED | VERIFIED | AuthService / auth_service | Histórico 06.2 · Cinco cierres seguidos de 401 con la credencial anterior en smoke. El propietario acreditó cierre y retorno en Android. |
| RF01.09 | PARTIAL | PARTIAL | AuthService / auth_service | Histórico 06.2 · Navegación por rol y 403 observados. La plataforma declarada no confiere permisos. Pendiente cotejar restricciones académicas por cliente. |
| RF02.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Histórico 06.2 · Alta móvil acreditada y límite de 500 en el código. Falta acreditar 500 y 501 tanto en la app como en la API. |
| RF02.02 | PARTIAL | PARTIAL | PostService / PublicationRetention | Histórico 06.2 · Imágenes ordenadas y titularidad con fixtures. Pendientes optimización y carga de cinco archivos con rechazo del sexto en aplicación. |
| RF02.03 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Histórico 06.2 · Puntuaciones 4 y 3 persistidas en la prueba de comunidad. Cubrir extremos y valores inválidos desde el cliente. |
| RF02.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Histórico 06.2 · Vista previa en create_post_screen.dart. Comparar conjunto de fotos, texto y estrellas antes y después de guardar. |
| RF02.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Histórico 06.2 · Edición en Android y prueba HTTP de medios, dueño y rechazo fuera de plazo. Falta el límite exacto de 24 h en cliente. |
| RF02.06 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Histórico 06.2 · Historial V7 restringido al autor y foto anterior probados en HTTP. Verificar versión, fecha y orden en pantalla. |
| RF02.07 | PARTIAL | PARTIAL | PostService / PublicationRetention | Histórico 06.2 · Retirada inmediata y purga local probadas. Confirmar diálogo en móvil y política de evidencias y medios compartidos. |
| RF02.08 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Histórico 06.2 · Ocultar y republicar cambia el recuento en la prueba de comunidad. Falta recorrido visual de autor y tercero. |
| RF02.09 | VERIFIED | VERIFIED | PostService / PublicationRetention | Histórico 06.2 · Custodia local restringida. privateFollowAndSevenDayRetention conserva revisiones al día 6 y purga texto y referencias al 8. No acredita borrado remoto ni define custodio. |
| RF02.10 | PARTIAL | PARTIAL | PostService / PublicationRetention | Histórico 06.2 · Borrador y publicación operativos en API. Falta acreditar ciclo de revisión y descarte extremo a extremo. |
| RF03.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | Histórico 06.2 · search_screen.dart permite criterios combinados. Pendiente comparar homónimos y ubicaciones con el catálogo. |
| RF03.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | Histórico 06.2 · Hay filtros de precio, distancia y nota. Validar límites, reinicio y permiso denegado. |
| RF03.03 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Histórico 06.2 · Orden y geolocalización implementados parcialmente. Pendiente contraste de relevancia y distancia con coordenadas controladas. |
| RF03.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | Histórico 06.2 · Prueba HTTP de página de hasta 20. Falta navegación de más de 40 filas sin duplicados ni huecos. |
| RF03.05 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Histórico 06.2 · Ficha visitada en Android, menú poblado en API. Pendientes galería y horario especial con precios y reseñas en móvil. |
| RF03.06 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Histórico 06.2 · Favoritos persistentes aceptados. Teselas externas bloqueadas en laboratorio. Validar marcadores y equivalencia de proveedor. |
| RF03.07 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Histórico 06.2 · Prioridad por seguimiento y cercanía. Sin evidencia de combinación completa de preferencias ni comparación entre perfiles. |
| RF03.08 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Histórico 06.2 · Caché pública probada en Flutter. Falta modo avión y reconexión. Revisar revocación durante la hora de vigencia y separación de sesiones. |
| RF03.09 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | Histórico 06.2 · Historial local autenticado. Confirmar aislamiento entre cuentas y que el visitante ni graba ni consulta búsquedas privadas. |
| RF03.10 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Histórico 06.2 · Consulta visitante confirmada por el propietario. Revisar invitación al login frente a acciones ocultas y escrituras anónimas. |
| RF04.01 | PARTIAL | PARTIAL | SocialController / UserService | Histórico 06.2 · Like móvil acreditado y unicidad y contadores concurrentes en MySQL. Falta propagación entre clientes y animación. |
| RF04.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Histórico 06.2 · Comentarios móviles y rechazo de tercer nivel en HTTP. Verificar 200 y 201 caracteres e hilo de dos niveles en Android. |
| RF04.03 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Histórico 06.2 · Reporte 201, borrado ajeno 404 y propio 204 en prueba de comunidad. Falta reflejo en ambos clientes. |
| RF04.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Histórico 06.2 · Seguimiento concurrente idempotente y baja en pruebas Java. Cotejar contadores visuales tras recarga. |
| RF04.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Histórico 06.2 · Sugerencias disponibles. Falta conjunto de exclusión propio, inactivo y ya seguido. |
| RF04.06 | PARTIAL | PARTIAL | SocialController / UserService | Histórico 06.2 · Solicitud concurrente única en HTTP, bandeja del titular y señales de dos clientes. Conservar seguidores al privatizar. Al publicar, cancelar entrantes sin convertirlos en seguidores. Falta caracterizar copias desconectadas. |
| RF04.07 | PARTIAL | PARTIAL | SocialController / UserService | Histórico 06.2 · Avisos en aplicación. Envíos externos pendientes de consentimiento, proveedor y comprobación. |
| RF05.01 | PARTIAL | PARTIAL | BusinessController / VenueController | RestaurantController registra la decisión original y devolución motivada. Pendiente expediente legal y aceptación de reenvío. |
| RF05.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Histórico 06.2 · Perfil y horarios en panel con control de dueño. Completar edición de datos de contacto y rechazo cruzado por campo. |
| RF05.03 | PARTIAL | PARTIAL | BusinessController / VenueController | Histórico 06.2 · Galería admite medio propio y rechaza ajeno en HTTP. Validar orden, retirada y asociación externa. |
| RF05.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Histórico 06.2 · CRUD y rechazo a otro dueño en managerWorkflowsAndExports. Chrome cambió disponibilidad y volvió a leerla. Falta comprobar la carta en Android. |
| RF05.05 | PARTIAL | PARTIAL | BusinessController / VenueController | Histórico 06.2 · Se registran tres revisiones en el ensayo de carta. Falta validar foto retenida, titularidad y acceso visual al historial. |
| RF05.06 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Histórico 06.2 · Horario habitual y excepción persistidos, reserva de día cerrado rechazada con 409. Cotejar horario en móvil. |
| RF05.07 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Histórico 06.2 · Propietario confirmó alta, desactivación, reactivación y retiro en ambos clientes. PromotionLifecycle cubre el plazo. Falta verificar el evento como modalidad independiente. |
| RF05.08 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Android y Web acreditados por el propietario hasta cancelación, sobreaforo y rechazo anticipado. Confirmar el nuevo error en formulario, cámara y entrada válida. |
| RF05.09 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Histórico 06.2 · BusinessController conserva versiones y filtra reseñas visibles. Validar historial en restaurant_profile_screen y purga. |
| RF05.10 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Histórico 06.2 · Prueba de comunidad verificó cantidad y promedio y ocultación. Contrastar dos calificaciones y cambios de privacidad desde ficha y catálogo. |
| RF05.11 | PARTIAL | PARTIAL | BusinessController / VenueController | Histórico 06.2 · Aprobación y visibilidad por estado. Pendiente propagación en otra sesión sin recarga. |
| RF06.01 | PARTIAL | PARTIAL | StaffController / moderation_screen | InstitutionController permite nombre, contraseña y sesiones propias. Validar en ambos cargos institucionales sin alterar el rol. |
| RF06.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | Histórico 06.2 · Acceso y logout de ambos roles acreditados, restricciones HTTP probadas. Completar cotejo de fila y bloqueo de toda acción social. |
| RF06.03 | PARTIAL | PARTIAL | StaffController / moderation_screen | Panel con pendientes, escalados, resueltos y actuaciones. Revisar lectura visual de los totales. |
| RF06.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | Reporte, advertencia, recepción y escalamiento aceptados antes de 06.3. Verificar separación visual y filtros actuales. |
| RF06.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | Histórico 06.2 · Ocultamiento y rechazo de segunda decisión probados por HTTP. Falta validar aprobar y eliminar con efecto en clientes. |
| RF06.06 | PARTIAL | PARTIAL | StaffController / moderation_screen | Histórico 06.2 · Regla básica de repetición sobre comentarios reportados. Faltan repetición límite, falsos positivos y otros supuestos. |
| RF06.07 | PARTIAL | PARTIAL | StaffController / moderation_screen | StaffController y V11 distinguen suspensión, baja independiente y finalización justificada. Validar levantamiento visual y avisos. |
| RF06.08 | PARTIAL | PARTIAL | StaffController / moderation_screen | RestaurantController y decisiones_local conservan la primera aprobación. Validar ciclo completo y efecto sobre agenda y empleados. |
| RF06.09 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | El propietario acreditó advertencia y nota. Cotejar las nuevas tarjetas e historial de cierre. |
| RF06.10 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | ReportFiles genera dos hojas y PDF interno con periodo, identificador de contenido y justificación. Revisar filtros y presentación en lector externo. |
| RF06.11 | PARTIAL | PARTIAL | StaffController / moderation_screen | Invitación, modificación, permisos y reincorporación aceptados. VenueController incorpora avisos de las transiciones. Pendiente aceptación de campana y alcance de la rúbrica. |
| RF07.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | Histórico 06.2 · POST de visita y diferencia entre períodos probados en HTTP. Falta abrir ficha móvil y cotejar incremento por establecimiento. Una apertura puede repetirse. |
| RF07.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | Histórico 06.2 · Consultas SQL sobre reseñas visibles, no porcentajes fijos. Verificar cada agregado ante bajas, ocultación y cambios de privacidad. |
| RF07.03 | VERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | El selector anterior se validó en Chrome. La nueva selección de periodos en español requiere aceptación visual. |
| RF07.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | El propietario confirmó alta y retirada. En V11 dos grupos visibles y ninguno inferior a cinco. Falta cotejar revocación tras volver a iniciar y nueva exportación. |
| RF07.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | Prueba HTTP con tres titulares adicionales y comparación agregada. Comprobar lectura del panel y supresión visual con un grupo insuficiente. |
| RF07.06 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | Los siete indicadores anteriores coincidieron según el propietario. En V11 se validaron PDF multipágina y XML de siete hojas. Falta comparar el diseño nuevo en Web, lector PDF y hoja de cálculo. |
| RF07.07 | PARTIAL | PARTIAL | AnalyticsController / ReportFiles | El propietario verificó frecuencia, cambio y desactivación en MySQL. El corte ahora sigue Bogotá. Entrega externa sin acreditar. |
| RF07.08 | PARTIAL | PARTIAL | AnalyticsController / ReportFiles | AnalyticsController y analytics_dashboard diferencian creación de reservas y día de cita. Verificar en el panel la lectura de comparativas y desglose de franjas. |
| RF08.01 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Histórico 06.2 · Aviso de interacción, preferencias y vinculación de dispositivo implementados. Faltan permiso nativo y comprobación de push. |
| RF08.02 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Histórico 06.2 · Aviso a seguidores al publicar y comprobación de elegibilidad. Falta acreditar apertura tras pérdida de permisos. |
| RF08.03 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Histórico 06.2 · NoticeEmailTransport preparado por opción explícita. Sin evidencia de recepción del proveedor. |
| RF08.04 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Histórico 06.2 · Seguridad simulada separada. PQRS, reservas y aprobación tienen eventos. Faltan confirmaciones externas y programación integral. |
| RF08.05 | BLOCKED | BLOCKED | NoticeOutbox / NotificationController | Histórico 06.2 · Recuperación simulada. Proveedor intencionalmente deshabilitado en este entorno. |
| RF08.06 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Histórico 06.2 · REST por titular y lectura individual y masiva. Filtros, contador y archivo lógico en cliente. Pendiente aceptar cada rol. |
| RF08.07 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Bandeja filtrable por tipos presentes, incluidos equipo y moderación. Verificar avisos y recuperación tras reconectar. |
| RF08.08 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Histórico 06.2 · Preferencias persistentes por canal y tipo, silencio temporal. Seguridad independiente. Validar preferencias con transporte real. |
| RF08.09 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Histórico 06.2 · Bandeja y avisos de reserva, aprobación y reseña. Falta acreditar cada destino y entrega externa. |
| RF08.10 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Avisos internos de escalamiento y PQRS. Personal autorizado debe revisar campana y navegación. |
| RF09.01 | PARTIAL | PARTIAL | PqrsController / SocialController | Histórico 06.2 · Propietario confirmó entrada, creación y radicado. Faltan cuatro tipos y nueva solicitud tras cierre. |
| RF09.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PqrsController / SocialController | Histórico 06.2 · Propietario confirmó copia e historial cronológico. Revisar los nuevos horarios de Bogotá y varias respuestas. |
| RF09.03 | VERIFIED | VERIFIED | PqrsController / SocialController | Histórico 06.2 · Autoasignación explícita en Chrome con PUT 200, empleado responsable y transición a gestión. No se acredita reasignación a terceros. |
| RF09.04 | PARTIAL | PARTIAL | PqrsController / SocialController | Histórico 06.2 · Propietario confirmó asignación, resolución, respuesta y cierre persistente y sincronizado. Mantener pendiente la regla de reapertura. |
| RF09.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PqrsController / SocialController | Histórico 06.2 · Cierre aceptado y sin acción repetida. Verificar etiquetas y epoch en PQRS Web y Android. |
| RF09.06 | PARTIAL | PARTIAL | PqrsController / SocialController | Histórico 06.2 · Notificación interna de cierre aceptada. Entrega externa aún sin verificar. |
| RF09.07 | PARTIAL | PARTIAL | PqrsController / SocialController | Histórico 06.2 · Historial hasta cierre aceptado. Probar conflicto simultáneo de dos responsables. |
| RF10.01 | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | LiveUpdates / InboxSettings | Histórico 06.2 · Flutter Map, ubicación y distancia presentes. Ratificar equivalencia con Google Maps y validar con teselas autorizadas. |
| RF10.02 | BLOCKED | BLOCKED | LiveUpdates / InboxSettings | Histórico 06.2 · Integración firmada y propiedad probadas con dobles. Sin carga, optimización ni eliminación reales en este laboratorio. |
| RF10.03 | PARTIAL | PARTIAL | LiveUpdates / InboxSettings | Histórico 06.2 · Contrato de alta, renovación y baja por sesión de cliente en V8. SDK Firebase no instalado. Push Android y Web pendientes. |
| RF10.04 | BLOCKED | BLOCKED | LiveUpdates / InboxSettings | Histórico 06.2 · BrevoSecurityEmailProvider y NoticeEmailTransport separados. Validación externa requiere autorización, remitente y credencial nueva. |
| RF10.05 | PARTIAL | PARTIAL | LiveUpdates / InboxSettings | Histórico 06.2 · Consentimiento estadístico opcional implementado. Auditar transmisiones reales antes de activar proveedores. |
| RF10.06 | PARTIAL | PARTIAL | LiveUpdates / InboxSettings | Histórico 06.2 · WebSocket autenticado con dos conexiones, rechazo de pase repetido y revocación. Relectura REST tras señal. Falta probar todos los recursos y condiciones de desconexión. |
| RF11.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Histórico 06.2 · BCrypt y límite de 72 bytes cubiertos en Java. Pendiente validación de mensajes en ambos formularios. |
| RF11.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Histórico 06.2 · Login y JWT firmados probados en backend. Contrastar todos los claims y configuración efectiva sin registrar tokens. |
| RF11.03 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | El propietario confirmó persistencia al abrir de nuevo. Android Keystore y sessionStorage se mantienen. Pérdida durante actualización no atribuida. |
| RF11.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Histórico 06.2 · Validación y revocación HTTP probadas. Queda documentar el tratamiento de cambios administrativos directos y cotejar la cobertura histórica. |
| RF11.05 | PARTIAL | PARTIAL | SecurityConfig / TokenStorage | Histórico 06.2 · 403 en accesos cruzados y control por dueño de restaurante. No usar X-Platform para elevar privilegios. |
| RF11.06 | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | SecurityConfig / TokenStorage | Histórico 06.2 · Visitante consultó la ficha y comentarios. Ratificar excepción pública de UC-03 frente a RF11. |
| RF11.07 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Histórico 06.2 · Persistencia por tipo de cuenta en Java. Verificar IP y plataforma declarada detrás del intermediario previsto. |
| RF11.08 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Histórico 06.2 · Rechazo por estado y controles de identidad en backend. Confirmar indistinguibilidad de errores en interfaz. |
| RF11.09 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Histórico 06.2 · Uso único, expiración y concurrencia cubiertos parcialmente en Java. Confirmar ventana de 15 minutos y recepción en buzón. |
| RF11.10 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Histórico 06.2 · Revocación 401 en los cinco perfiles. Pendiente inspección del artefacto final distribuible para descartar secretos. |
| UC-01 · Clientes | PARTIAL | PARTIAL | DEMO-06.1 · UC-01 | Histórico 06.2 · Android acreditó login, perfil y cierre. Falta alta y recuperación con recepción de correo. |
| UC-02 · Publicaciones | PARTIAL | PARTIAL | DEMO-06.1 · UC-02 | Histórico 06.2 · Creación y edición acreditadas. Falta ciclo multimedia completo con historial y borrado. |
| UC-03 · Búsqueda y favoritos | PARTIAL | PARTIAL | DEMO-06.1 · UC-03 | Histórico 06.2 · Visitante y favoritos aceptados. Pendientes permisos, ubicación y sincronización de caché. |
| UC-04 · Interacción social | PARTIAL | PARTIAL | DEMO-06.1 · UC-04 | Histórico 06.2 · La aprobación privada y los avisos tienen contratos por titular. Faltan todas las transiciones visuales en dos plataformas. |
| UC-05 · Notificaciones del Foodie | PARTIAL | PARTIAL | DEMO-06.1 · UC-05 | Histórico 06.2 · Bandeja, filtro, preferencias y lectura. Faltan envío externo y apertura de todos los destinos. |
| UC-06 · PQRS del cliente | PARTIAL | PARTIAL | DEMO-06.1 · UC-06 | Histórico 06.2 · El propietario verificó hasta el cierre y el aviso interno. Pendiente entrega externa. |
| UC-07 · Gestión del restaurante | PARTIAL | PARTIAL | DEMO-06.1 · UC-07 | Histórico 06.2 · Carta, promociones y reservas sincronizadas según aceptación previa. Confirmar baja desde Foodie y retiro administrativo en las interfaces. Pendientes expediente legal y capacidad. |
| UC-08 · Reportes y analítica | PARTIAL | PARTIAL | DEMO-06.1 · UC-08 | Contrastar PDF y XLSX nuevos con panel, calendarios y programación. |
| UC-09 · Avisos al restaurante | PARTIAL | PARTIAL | DEMO-06.1 · UC-09 | Histórico 06.2 · Bandeja del titular conectada. Verificar cada tipo y enlace en el panel. |
| UC-10 · Empleados del local | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · UC-10 | Alta, edición, inactivación y regreso aceptados. Probar aviso de participación y restricciones de recepción. |
| UC-11 · Moderación | PARTIAL | PARTIAL | DEMO-06.1 · UC-11 | Escalamiento y advertencia aceptados. Validar levantamiento y negativa a moderador en la interfaz. |
| UC-12 · PQRS del empleado | PARTIAL | PARTIAL | DEMO-06.1 · UC-12 | Histórico 06.2 · Cierre administrativo aceptado. Contrastar responsables, fechas y restricciones del historial. |
| UC-13 · Avisos internos | PARTIAL | PARTIAL | DEMO-06.1 · UC-13 | Histórico 06.2 · Alertas de moderación por empleado y contador. Falta recorrido de escalamiento. |
| UC-14 · Acceso seguro | PARTIAL | PARTIAL | DEMO-06.1 · UC-14 | Histórico 06.2 · Cuatro roles, rechazo 401 y 403 y revocación acreditados. Pendiente confirmar excepciones de visitante y recuperación real. |
| N01 · Respuesta | PARTIAL | PARTIAL | DEMO-06.1 · N01 | Histórico 06.2 · Carga e interacción observadas. Medir latencia de recorridos locales y feedback. |
| N02 · Concurrencia | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · N02 | Histórico 06.2 · Agregaciones SQL y algunas pruebas concurrentes. Medir consultas y tiempo con dos sesiones. |
| N03 · Fluidez móvil | PARTIAL | PARTIAL | DEMO-06.1 · N03 | Histórico 06.2 · APK compilado. Medir memoria y fluidez en dispositivo con la versión actual. |
| N04 · Escalabilidad | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · N04 | Histórico 06.2 · API y persistencia separadas. Pendiente documentar estado compartido y tareas programadas ante réplicas sin exigir inversión. |
| N05 · Usabilidad | PARTIAL | PARTIAL | DEMO-06.1 · N05 | Histórico 06.2 · Recorridos humanos anteriores y automatización Web. Validar comprensión de textos, estados y navegación. |
| N06 · Accesibilidad | PARTIAL | PARTIAL | DEMO-06.1 · N06 | Histórico 06.2 · Chrome identifica botones, filtros y campos. Falta lector de pantalla, contraste y teclado. |
| N07 · Adaptabilidad | PARTIAL | PARTIAL | DEMO-06.1 · N07 | Histórico 06.2 · Validado panel a 1500 × 1000. Faltan orientación y anchuras pequeñas. |
| N08 · Acceso | PARTIAL | PARTIAL | DEMO-06.1 · N08 | Histórico 06.2 · Se probaron roles, cierre y revocación local. Falta verificar el correo real y la recuperación integral. |
| N09 · Protección de datos | PARTIAL | PARTIAL | DEMO-06.1 · N09 | Histórico 06.2 · Keystore Android y minimización en QR. Web sigue accesible a JavaScript. Revisar permisos y privacidad con proveedores. |
| N10 · Validación | PARTIAL | PARTIAL | DEMO-06.1 · N10 | Histórico 06.2 · Hay límites y titularidad. Faltan entradas inválidas en todos los formularios nuevos. |
| N11 · Disponibilidad | PARTIAL | PARTIAL | DEMO-06.1 · N11 | Histórico 06.2 · Salud disponible puntualmente. Falta ensayo de sesión completa de sustentación. |
| N12 · Tolerancia a fallos | PARTIAL | PARTIAL | DEMO-06.1 · N12 | Histórico 06.2 · Estado de sesión sin conexión observado en Android. Faltan recuperación integral, GPS y privacidad ante desconexión prolongada. |
| N13 · Integridad | PARTIAL | PARTIAL | DEMO-06.1 · N13 | Histórico 06.2 · V9 se instaló en limpio y sobre una copia V8. Se conservaron ocho entradas de Flyway. Sigue pendiente la incompatibilidad histórica de V5 con utf8mb4_0900_ai_ci. |
| N14 · Modularidad | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · N14 | Histórico 06.2 · Capas identificadas. Revisar lógica concentrada en controladores y reutilización. |
| N15 · Documentación | PARTIAL | PARTIAL | DEMO-06.1 · N15 | Histórico 06.2 · Contratos de preferencias y dispositivos, aislamiento y procedimiento de recuperación documentados. Pendiente validación de proveedores. |
| N16 · Pruebas | VERIFIED | VERIFIED | DEMO-06.1 · N16 | Consultar la regresión 06.3 al inicio de esta página. Se mantienen los resultados anteriores solo como histórico. |
| N17 · Plataformas | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | DEMO-06.1 · N17 | Histórico 06.2 · Android y Web compilados. Definir expectativa de iOS y probarla si aplica. |
| N18 · Portabilidad | PARTIAL | PARTIAL | DEMO-06.1 · N18 | Histórico 06.2 · Adaptadores de correo y archivos. Pendientes servicios de mapa y mensajería y comportamiento desconectado. |
| N19 · Privacidad | PARTIAL | PARTIAL | DEMO-06.1 · N19 | Consentimiento opcional con eliminación y umbral de cinco. Revisar custodia de informes descargados y plazos. |
| N20 · Términos | PARTIAL | PARTIAL | DEMO-06.1 · N20 | Secciones académicas, versión y constancia si existe. Pendiente fecha formal, canales definitivos y revisión jurídica. |
