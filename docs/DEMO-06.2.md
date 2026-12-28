# SavorSync · Continuidad DEMO-06.2

Base 5159655. Se conservan las 99 obligaciones funcionales, los 14 casos de uso y las 20 obligaciones no funcionales de [DEMO-06.1](DEMO-06.1.md). Las filas sin nueva evidencia mantienen la justificación histórica. Los archivos indican dónde revisar la implementación. No implican por sí mismos una ejecución. La aceptación del propietario corresponde al ciclo anterior. El nuevo QR requiere aceptación independiente.

## Ejecución de referencia

- Java y MySQL sintéticos. 139 pruebas ejecutadas, 137 correctas inicialmente. Las dos variantes DML de MysqlMigrationValidationTest aún exigían las 38 tablas y 52 claves de V9. Al exigir las 43 tablas y 64 claves de V10, pasaron las dos sobre MySQL 8.0 y 8.4. No se omitieron ni abortaron pruebas Java. Es un resultado consolidado con repetición focalizada.
- SessionMySqlTest cubre en HTTP y MySQL el último cupo concurrente, el ingreso único, el alcance de las membresías y la retirada de acceso. Prueba consentimiento, supresión de muestras pequeñas, retirada del permiso, escalamiento, suspensión, caducidad, revocación y cabeceras de archivo de moderación. La descarga visual de estos nuevos informes sigue pendiente.
- Flutter. 38 pruebas aprobadas en la ejecución final. Dos intentos anteriores interrumpidos. Se corrigió el aislamiento del almacén de pruebas y la retención de la cola de operaciones. demo062_test comprueba migración, lectura fallida, cambio de sesión, QR acotado, plazo de ingreso, hora y acceso a términos. Análisis con 11 observaciones informativas, sin errores ni advertencias.
- V10 con checksum 107133499 y SHA-256 `CF384EDA32B4CB389CB8FE52E223EFCA093DB07E1D275E17C79B54AF360C4FA7`. Desde cero y sobre copia V9 restaurada, validación y segunda ejecución sin pendientes. 43 tablas, 64 claves foráneas y 41 triggers en ambos esquemas. La copia histórica V9 sigue separada.
- El backend test usa Hibernate validate y red aislada. Las pruebas con dobles no acreditan correo, imágenes, teselas ni push externos. NoticeEmailTransportTest cubre aceptación, límite y fallo ambiguo. P0 continúa abierto.

Las equivalencias Flutter Web frente a React, JWT frente a Firebase Auth y Flutter Map frente a Google Maps siguen pendientes de aprobación académica. iOS no se ha acreditado. La suspensión temporal y las franjas horarias son decisiones de la demo. El aforo de hoy no reconstruye el aforo histórico. La cifra de ingresos representa personas de reservas registradas, no permanencia física ni salidas. Los umbrales de comparación y demografía reducen la identificación directa pero no garantizan anonimato ante consultas sucesivas.

## Artefactos y aceptación local

| Artefacto con entrada lib/main.dart | Bytes | SHA-256 |
|---|---:|---|
| Android debug · app-debug.apk | 181375288 | `7DD6EC86F078CEF2C5BE10C6AD8D4D6204439F39CAB6750B9FAAFDF3149D9921` |
| Web release · main.dart.js | 3752606 | `1B76DB539766AFAFD5E48ED4D97B98054536C4D0F8F56D49F3FA4DBA12F7DE2D` |

Los dos artefactos apuntan a la API de laboratorio. En Web se comprobó HTTP 200 para la página, el arranque, la aplicación, el lector de ingreso y CanvasKit. Se comprobó el origen permitido por CORS y un rechazo 403. La autorización de equipo sin sesión respondió 401. Se verificaron los recursos Roboto y la licencia en el APK. No se instaló en un dispositivo.

Se verificó ReportFiles con 121 filas sintéticas. El PDF contiene tres páginas y nueve desplazamientos de objetos correctos. Las cinco partes XML de XLSX se analizaron con 121 filas y cero fórmulas. La prueba en memoria complementa las comprobaciones HTTP. El diálogo QR conservó 190 por 190 en Flutter. No se probó la cámara física.

### Aceptación pendiente agrupada

1. Foodie en Android. Actualizar sin desinstalar para comprobar la sesión anterior, cerrar sesión, cambiar cuenta y revisar términos y consentimiento.
2. Restaurante y Foodie. Establecer aforo, invitar un miembro, registrar una entrada en ventana por cámara o código, rechazar repetición, comprobar actualización y retirar acceso.
3. Moderador y sistema. Escalar un caso sintético, consultar sanción, descargar y abrir los dos informes filtrados. Comparar las fechas de un caso de soporte entre dispositivos.
4. Restaurante. Consultar referencia de categoría y demografía con muestras suficientes e insuficientes, revocar un consentimiento y revisar el historial de respuesta.

No se autoriza despliegue. Siguen pendientes las operaciones con proveedores, revisión académica y jurídica, pruebas de cámara y ubicación, aceptación de la sesión física y la firma de distribución.

## Recuento funcional actual

- IMPLEMENTED_UNVERIFIED · 43
- SCOPE_DECISION_REQUIRED · 3
- PARTIAL · 46
- VERIFIED · 4
- BLOCKED · 3

## Obligaciones

| ID | Anterior | Actual | Referencia | Evidencia y pendiente |
|---|---|---|---|---|
| RF01.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AuthService / auth_service | AuthController y register_screen exigen versión de términos. Validar alta y rechazo de versión caducada en los clientes. |
| RF01.02 | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | AuthService / auth_service | Se conserva el rol solicitado y se exige aprobación. Ratificar la secuencia ante la redacción del manual y separar aprobación del local. |
| RF01.03 | PARTIAL | PARTIAL | AuthService / auth_service | Desafíos OTP y reenvío probados con proveedor simulado. La entrega y la verificación de buzón siguen pendientes. |
| RF01.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AuthService / auth_service | Cinco inicios válidos en HTTP y tres roles en Chrome. Verificar la plataforma y el vencimiento en ambos clientes. |
| RF01.05 | PARTIAL | PARTIAL | AuthService / auth_service | Edición de perfil aceptada en Android. Pendiente foto propia servida tras recargar y privacidad de datos en terceros. |
| RF01.06 | PARTIAL | PARTIAL | AuthService / auth_service | Restablecimiento con proveedor simulado y revocación en SessionMySqlTest. Falta recepción y recorrido de interfaz completo. |
| RF01.07 | PARTIAL | PARTIAL | AuthService / auth_service | Desactivación y rechazo de la sesión en HTTP. Falta validar rehabilitación completa y el estado que ve el usuario. |
| RF01.08 | VERIFIED | VERIFIED | AuthService / auth_service | Cinco cierres seguidos de 401 con la credencial anterior en smoke. El propietario acreditó cierre y retorno en Android. |
| RF01.09 | PARTIAL | PARTIAL | AuthService / auth_service | Navegación por rol y 403 observados. La plataforma declarada no confiere permisos. Pendiente cotejar restricciones académicas por cliente. |
| RF02.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Alta móvil acreditada y límite de 500 en el código. Falta acreditar 500 y 501 tanto en la app como en la API. |
| RF02.02 | PARTIAL | PARTIAL | PostService / PublicationRetention | Imágenes ordenadas y titularidad con fixtures. Pendientes optimización y carga de cinco archivos con rechazo del sexto en aplicación. |
| RF02.03 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Puntuaciones 4 y 3 persistidas en la prueba de comunidad. Cubrir extremos y valores inválidos desde el cliente. |
| RF02.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Vista previa en create_post_screen.dart. Comparar conjunto de fotos, texto y estrellas antes y después de guardar. |
| RF02.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Edición en Android y prueba HTTP de medios, dueño y rechazo fuera de plazo. Falta el límite exacto de 24 h en cliente. |
| RF02.06 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Historial V7 restringido al autor y foto anterior probados en HTTP. Verificar versión, fecha y orden en pantalla. |
| RF02.07 | PARTIAL | PARTIAL | PostService / PublicationRetention | Retirada inmediata y purga local probadas. Confirmar diálogo en móvil y política de evidencias y medios compartidos. |
| RF02.08 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PostService / PublicationRetention | Ocultar y republicar cambia el recuento en la prueba de comunidad. Falta recorrido visual de autor y tercero. |
| RF02.09 | VERIFIED | VERIFIED | PostService / PublicationRetention | Custodia local restringida. privateFollowAndSevenDayRetention conserva revisiones al día 6 y purga texto y referencias al 8. No acredita borrado remoto ni define custodio. |
| RF02.10 | PARTIAL | PARTIAL | PostService / PublicationRetention | Borrador y publicación operativos en API. Falta acreditar ciclo de revisión y descarte extremo a extremo. |
| RF03.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | search_screen.dart permite criterios combinados. Pendiente comparar homónimos y ubicaciones con el catálogo. |
| RF03.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | Hay filtros de precio, distancia y nota. Validar límites, reinicio y permiso denegado. |
| RF03.03 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Orden y geolocalización implementados parcialmente. Pendiente contraste de relevancia y distancia con coordenadas controladas. |
| RF03.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | Prueba HTTP de página de hasta 20. Falta navegación de más de 40 filas sin duplicados ni huecos. |
| RF03.05 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Ficha visitada en Android, menú poblado en API. Pendientes galería y horario especial con precios y reseñas en móvil. |
| RF03.06 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Favoritos persistentes aceptados. Teselas externas bloqueadas en laboratorio. Validar marcadores y equivalencia de proveedor. |
| RF03.07 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Prioridad por seguimiento y cercanía. Sin evidencia de combinación completa de preferencias ni comparación entre perfiles. |
| RF03.08 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Caché pública probada en Flutter. Falta modo avión y reconexión. Revisar revocación durante la hora de vigencia y separación de sesiones. |
| RF03.09 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | search_screen / RestaurantRepository | Historial local autenticado. Confirmar aislamiento entre cuentas y que el visitante ni graba ni consulta búsquedas privadas. |
| RF03.10 | PARTIAL | PARTIAL | search_screen / RestaurantRepository | Consulta visitante confirmada por el propietario. Revisar invitación al login frente a acciones ocultas y escrituras anónimas. |
| RF04.01 | PARTIAL | PARTIAL | SocialController / UserService | Like móvil acreditado y unicidad y contadores concurrentes en MySQL. Falta propagación entre clientes y animación. |
| RF04.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Comentarios móviles y rechazo de tercer nivel en HTTP. Verificar 200 y 201 caracteres e hilo de dos niveles en Android. |
| RF04.03 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Reporte 201, borrado ajeno 404 y propio 204 en prueba de comunidad. Falta reflejo en ambos clientes. |
| RF04.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Seguimiento concurrente idempotente y baja en pruebas Java. Cotejar contadores visuales tras recarga. |
| RF04.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SocialController / UserService | Sugerencias disponibles. Falta conjunto de exclusión propio, inactivo y ya seguido. |
| RF04.06 | PARTIAL | PARTIAL | SocialController / UserService | Solicitud concurrente única en HTTP, bandeja del titular y señales de dos clientes. Conservar seguidores al privatizar. Al publicar, cancelar entrantes sin convertirlos en seguidores. Falta caracterizar copias desconectadas. |
| RF04.07 | PARTIAL | PARTIAL | SocialController / UserService | Avisos en aplicación. Envíos externos pendientes de consentimiento, proveedor y comprobación. |
| RF05.01 | PARTIAL | PARTIAL | BusinessController / VenueController | Alta vinculada al dueño y aprobación separada. Falta expediente legal sintético, rechazo motivado y reenvío. |
| RF05.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Perfil y horarios en panel con control de dueño. Completar edición de datos de contacto y rechazo cruzado por campo. |
| RF05.03 | PARTIAL | PARTIAL | BusinessController / VenueController | Galería admite medio propio y rechaza ajeno en HTTP. Validar orden, retirada y asociación externa. |
| RF05.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | CRUD y rechazo a otro dueño en managerWorkflowsAndExports. Chrome cambió disponibilidad y volvió a leerla. Falta comprobar la carta en Android. |
| RF05.05 | PARTIAL | PARTIAL | BusinessController / VenueController | Se registran tres revisiones en el ensayo de carta. Falta validar foto retenida, titularidad y acceso visual al historial. |
| RF05.06 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Horario habitual y excepción persistidos, reserva de día cerrado rechazada con 409. Cotejar horario en móvil. |
| RF05.07 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Propietario confirmó alta, desactivación, reactivación y retiro en ambos clientes. PromotionLifecycle cubre el plazo. Falta verificar el evento como modalidad independiente. |
| RF05.08 | PARTIAL | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | El propietario confirmó el ciclo y el QR anterior. ReservationService y VenueController añaden aforo e ingreso. Validar cámara, entrada manual y concurrencia con dos administradores. |
| RF05.09 | PARTIAL | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | BusinessController conserva versiones y filtra reseñas visibles. Validar historial en restaurant_profile_screen y purga. |
| RF05.10 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | BusinessController / VenueController | Prueba de comunidad verificó cantidad y promedio y ocultación. Contrastar dos calificaciones y cambios de privacidad desde ficha y catálogo. |
| RF05.11 | PARTIAL | PARTIAL | BusinessController / VenueController | Aprobación y visibilidad por estado. Pendiente propagación en otra sesión sin recarga. |
| RF06.01 | PARTIAL | PARTIAL | StaffController / moderation_screen | Administración interna abre el formulario y el moderador no puede administrar personal. Regresión de desactivación. Falta alta completa y validar alcance de otros administradores. |
| RF06.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | Acceso y logout de ambos roles acreditados, restricciones HTTP probadas. Completar cotejo de fila y bloqueo de toda acción social. |
| RF06.03 | PARTIAL | PARTIAL | StaffController / moderation_screen | Indicadores reales. En Chrome los pendientes bajaron de dos a uno y las actuaciones subieron de cero a una tras recargar. Sin actualización en vivo. |
| RF06.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | Reportes de publicaciones visibles y reporte de comentario creado en pruebas. Falta visualización de cada tipo y transición de revisión. |
| RF06.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | Ocultamiento y rechazo de segunda decisión probados por HTTP. Falta validar aprobar y eliminar con efecto en clientes. |
| RF06.06 | PARTIAL | PARTIAL | StaffController / moderation_screen | Regla básica de repetición sobre comentarios reportados. Faltan repetición límite, falsos positivos y otros supuestos. |
| RF06.07 | PARTIAL | PARTIAL | StaffController / moderation_screen | StaffController y UserService implementan escalamiento y suspensión temporal con revocación. Validar reincidencia, plazos y notificación con la rúbrica. |
| RF06.08 | PARTIAL | PARTIAL | StaffController / moderation_screen | Panel de aprobación disponible. Verificar denegación, motivos, suspensión y reactivación con las dos autoridades. |
| RF06.09 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | Advertencia con nota registrada en Chrome. Cotejar actor, fecha y recurso de cada tipo de acción y acceso a historial. |
| RF06.10 | MISSING | IMPLEMENTED_UNVERIFIED | StaffController / moderation_screen | StaffController, ReportFiles y moderation_screen. Filtrar tipo, estado y fecha. Abrir PDF y XLSX y contrastar responsables en Web. |
| RF06.11 | SCOPE_DECISION_REQUIRED | PARTIAL | StaffController / moderation_screen | Membresías por local en VenueController. Validar alcance de agenda y recepción con UC-10. |
| RF07.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | POST de visita y diferencia entre períodos probados en HTTP. Falta abrir ficha móvil y cotejar incremento por establecimiento. Una apertura puede repetirse. |
| RF07.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | Consultas SQL sobre reseñas visibles, no porcentajes fijos. Verificar cada agregado ante bajas, ocultación y cambios de privacidad. |
| RF07.03 | VERIFIED | VERIFIED | AnalyticsController / ReportFiles | En Chrome se pasó de 30 a 14 días. Nueva consulta, serie de 14 días, barras y comparación 155 frente a 156 visitas. No mide personas únicas. |
| RF07.04 | BLOCKED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | ConsentController, AnalyticsController y academic_settings. Opcional por dimensión, mínimo cinco personas. Contrastar retiro del permiso y las vistas del dueño. |
| RF07.05 | MISSING | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | AnalyticsController y analytics_dashboard. Tres titulares externos de la categoría como mínimo. Verificar diferencia frente al promedio y supresión sin muestra. |
| RF07.06 | VERIFIED | IMPLEMENTED_UNVERIFIED | AnalyticsController / ReportFiles | PDF y XLSX anteriores aceptados en Chrome. ReportFiles cambió para admitir varias páginas y comparación. Reabrir los nuevos archivos en ambos formatos. |
| RF07.07 | PARTIAL | PARTIAL | AnalyticsController / ReportFiles | Semanal y mensual generan PDF local. Hay evidencia de generación controlada. Faltan entrega única, fallos y destinatario en buzón autorizado. |
| RF07.08 | PARTIAL | PARTIAL | AnalyticsController / ReportFiles | Siete indicadores y comparación descriptiva. Documentar límites de eventos reversibles y evitar inferir personas únicas o causalidad. |
| RF08.01 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Aviso de interacción, preferencias y vinculación de dispositivo implementados. Faltan permiso nativo y comprobación de push. |
| RF08.02 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Aviso a seguidores al publicar y comprobación de elegibilidad. Falta acreditar apertura tras pérdida de permisos. |
| RF08.03 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | NoticeEmailTransport preparado por opción explícita. Sin evidencia de recepción del proveedor. |
| RF08.04 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Seguridad simulada separada. PQRS, reservas y aprobación tienen eventos. Faltan confirmaciones externas y programación integral. |
| RF08.05 | BLOCKED | BLOCKED | NoticeOutbox / NotificationController | Recuperación simulada. Proveedor intencionalmente deshabilitado en este entorno. |
| RF08.06 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | REST por titular y lectura individual y masiva. Filtros, contador y archivo lógico en cliente. Pendiente aceptar cada rol. |
| RF08.07 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Historial y filtro por tipo. En reconexión se recupera el estado REST, sin garantizar reconstrucción de cada transición. |
| RF08.08 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Preferencias persistentes por canal y tipo, silencio temporal. Seguridad independiente. Validar preferencias con transporte real. |
| RF08.09 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Bandeja y avisos de reserva, aprobación y reseña. Falta acreditar cada destino y entrega externa. |
| RF08.10 | PARTIAL | PARTIAL | NoticeOutbox / NotificationController | Buzón por empleado para reportes, altas y PQRS. Escalamientos y aceptación de todos los destinos pendientes. |
| RF09.01 | PARTIAL | PARTIAL | PqrsController / SocialController | Propietario confirmó entrada, creación y radicado. Faltan cuatro tipos y nueva solicitud tras cierre. |
| RF09.02 | PARTIAL | IMPLEMENTED_UNVERIFIED | PqrsController / SocialController | Propietario confirmó copia e historial cronológico. Revisar los nuevos horarios de Bogotá y varias respuestas. |
| RF09.03 | VERIFIED | VERIFIED | PqrsController / SocialController | Autoasignación explícita en Chrome con PUT 200, empleado responsable y transición a gestión. No se acredita reasignación a terceros. |
| RF09.04 | PARTIAL | PARTIAL | PqrsController / SocialController | Propietario confirmó asignación, resolución, respuesta y cierre persistente y sincronizado. Mantener pendiente la regla de reapertura. |
| RF09.05 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | PqrsController / SocialController | Cierre aceptado y sin acción repetida. Verificar etiquetas y epoch en PQRS Web y Android. |
| RF09.06 | PARTIAL | PARTIAL | PqrsController / SocialController | Notificación interna de cierre aceptada. Entrega externa aún sin verificar. |
| RF09.07 | PARTIAL | PARTIAL | PqrsController / SocialController | Historial hasta cierre aceptado. Probar conflicto simultáneo de dos responsables. |
| RF10.01 | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | LiveUpdates / InboxSettings | Flutter Map, ubicación y distancia presentes. Ratificar equivalencia con Google Maps y validar con teselas autorizadas. |
| RF10.02 | BLOCKED | BLOCKED | LiveUpdates / InboxSettings | Integración firmada y propiedad probadas con dobles. Sin carga, optimización ni eliminación reales en este laboratorio. |
| RF10.03 | PARTIAL | PARTIAL | LiveUpdates / InboxSettings | Contrato de alta, renovación y baja por sesión de cliente en V8. SDK Firebase no instalado. Push Android y Web pendientes. |
| RF10.04 | BLOCKED | BLOCKED | LiveUpdates / InboxSettings | BrevoSecurityEmailProvider y NoticeEmailTransport separados. Validación externa requiere autorización, remitente y credencial nueva. |
| RF10.05 | PARTIAL | PARTIAL | LiveUpdates / InboxSettings | Consentimiento estadístico opcional implementado. Auditar transmisiones reales antes de activar proveedores. |
| RF10.06 | PARTIAL | PARTIAL | LiveUpdates / InboxSettings | WebSocket autenticado con dos conexiones, rechazo de pase repetido y revocación. Relectura REST tras señal. Falta probar todos los recursos y condiciones de desconexión. |
| RF11.01 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | BCrypt y límite de 72 bytes cubiertos en Java. Pendiente validación de mensajes en ambos formularios. |
| RF11.02 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Login y JWT firmados probados en backend. Contrastar todos los claims y configuración efectiva sin registrar tokens. |
| RF11.03 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | TokenStorage y MainActivity usan AndroidKeyStore y Web sessionStorage por pestaña. Falta comprobar migración en dispositivo y expiración. |
| RF11.04 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Validación y revocación HTTP probadas. Queda documentar el tratamiento de cambios administrativos directos y cotejar la cobertura histórica. |
| RF11.05 | PARTIAL | PARTIAL | SecurityConfig / TokenStorage | 403 en accesos cruzados y control por dueño de restaurante. No usar X-Platform para elevar privilegios. |
| RF11.06 | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | SecurityConfig / TokenStorage | Visitante consultó la ficha y comentarios. Ratificar excepción pública de UC-03 frente a RF11. |
| RF11.07 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Persistencia por tipo de cuenta en Java. Verificar IP y plataforma declarada detrás del intermediario previsto. |
| RF11.08 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Rechazo por estado y controles de identidad en backend. Confirmar indistinguibilidad de errores en interfaz. |
| RF11.09 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Uso único, expiración y concurrencia cubiertos parcialmente en Java. Confirmar ventana de 15 minutos y recepción en buzón. |
| RF11.10 | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | SecurityConfig / TokenStorage | Revocación 401 en los cinco perfiles. Pendiente inspección del artefacto final distribuible para descartar secretos. |
| UC-01 · Clientes | PARTIAL | PARTIAL | DEMO-06.1 · UC-01 | Android acreditó login, perfil y cierre. Falta alta y recuperación con recepción de correo. |
| UC-02 · Publicaciones | PARTIAL | PARTIAL | DEMO-06.1 · UC-02 | Creación y edición acreditadas. Falta ciclo multimedia completo con historial y borrado. |
| UC-03 · Búsqueda y favoritos | PARTIAL | PARTIAL | DEMO-06.1 · UC-03 | Visitante y favoritos aceptados. Pendientes permisos, ubicación y sincronización de caché. |
| UC-04 · Interacción social | PARTIAL | PARTIAL | DEMO-06.1 · UC-04 | La aprobación privada y los avisos tienen contratos por titular. Faltan todas las transiciones visuales en dos plataformas. |
| UC-05 · Notificaciones del Foodie | PARTIAL | PARTIAL | DEMO-06.1 · UC-05 | Bandeja, filtro, preferencias y lectura. Faltan envío externo y apertura de todos los destinos. |
| UC-06 · PQRS del cliente | PARTIAL | PARTIAL | DEMO-06.1 · UC-06 | El propietario verificó hasta el cierre y el aviso interno. Pendiente entrega externa. |
| UC-07 · Gestión del restaurante | PARTIAL | PARTIAL | DEMO-06.1 · UC-07 | Carta, promociones y reservas sincronizadas según aceptación previa. Confirmar baja desde Foodie y retiro administrativo en las interfaces. Pendientes expediente legal y capacidad. |
| UC-08 · Reportes y analítica | PARTIAL | PARTIAL | DEMO-06.1 · UC-08 | Fechas y exportación acreditadas. Faltan demografía autorizada y envío periódico. |
| UC-09 · Avisos al restaurante | PARTIAL | PARTIAL | DEMO-06.1 · UC-09 | Bandeja del titular conectada. Verificar cada tipo y enlace en el panel. |
| UC-10 · Empleados del local | SCOPE_DECISION_REQUIRED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · UC-10 | Invitación a Foodie y permisos locales agenda o recepción. Verificar alta, modificación y baja sin facultades globales. |
| UC-11 · Moderación | PARTIAL | PARTIAL | DEMO-06.1 · UC-11 | Cola y advertencia auditada. Completar revisión explícita y ciclo de sanción. |
| UC-12 · PQRS del empleado | PARTIAL | PARTIAL | DEMO-06.1 · UC-12 | Cierre administrativo aceptado. Contrastar responsables, fechas y restricciones del historial. |
| UC-13 · Avisos internos | PARTIAL | PARTIAL | DEMO-06.1 · UC-13 | Alertas de moderación por empleado y contador. Falta recorrido de escalamiento. |
| UC-14 · Acceso seguro | PARTIAL | PARTIAL | DEMO-06.1 · UC-14 | Cuatro roles, rechazo 401 y 403 y revocación acreditados. Pendiente confirmar excepciones de visitante y recuperación real. |
| N01 · Respuesta | PARTIAL | PARTIAL | DEMO-06.1 · N01 | Carga e interacción observadas. Medir latencia de recorridos locales y feedback. |
| N02 · Concurrencia | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · N02 | Agregaciones SQL y algunas pruebas concurrentes. Medir consultas y tiempo con dos sesiones. |
| N03 · Fluidez móvil | PARTIAL | PARTIAL | DEMO-06.1 · N03 | APK compilado. Medir memoria y fluidez en dispositivo con la versión actual. |
| N04 · Escalabilidad | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · N04 | API y persistencia separadas. Pendiente documentar estado compartido y tareas programadas ante réplicas sin exigir inversión. |
| N05 · Usabilidad | PARTIAL | PARTIAL | DEMO-06.1 · N05 | Recorridos humanos anteriores y automatización Web. Validar comprensión de textos, estados y navegación. |
| N06 · Accesibilidad | PARTIAL | PARTIAL | DEMO-06.1 · N06 | Chrome identifica botones, filtros y campos. Falta lector de pantalla, contraste y teclado. |
| N07 · Adaptabilidad | PARTIAL | PARTIAL | DEMO-06.1 · N07 | Validado panel a 1500 × 1000. Faltan orientación y anchuras pequeñas. |
| N08 · Acceso | PARTIAL | PARTIAL | DEMO-06.1 · N08 | Se probaron roles, cierre y revocación local. Falta verificar el correo real y la recuperación integral. |
| N09 · Protección de datos | PARTIAL | PARTIAL | DEMO-06.1 · N09 | Keystore Android y minimización en QR. Web sigue accesible a JavaScript. Revisar permisos y privacidad con proveedores. |
| N10 · Validación | PARTIAL | PARTIAL | DEMO-06.1 · N10 | Hay límites y titularidad. Faltan entradas inválidas en todos los formularios nuevos. |
| N11 · Disponibilidad | PARTIAL | PARTIAL | DEMO-06.1 · N11 | Salud disponible puntualmente. Falta ensayo de sesión completa de sustentación. |
| N12 · Tolerancia a fallos | PARTIAL | PARTIAL | DEMO-06.1 · N12 | Estado de sesión sin conexión observado en Android. Faltan recuperación integral, GPS y privacidad ante desconexión prolongada. |
| N13 · Integridad | PARTIAL | PARTIAL | DEMO-06.1 · N13 | V9 se instaló en limpio y sobre una copia V8. Se conservaron ocho entradas de Flyway. Sigue pendiente la incompatibilidad histórica de V5 con utf8mb4_0900_ai_ci. |
| N14 · Modularidad | IMPLEMENTED_UNVERIFIED | IMPLEMENTED_UNVERIFIED | DEMO-06.1 · N14 | Capas identificadas. Revisar lógica concentrada en controladores y reutilización. |
| N15 · Documentación | PARTIAL | PARTIAL | DEMO-06.1 · N15 | Contratos de preferencias y dispositivos, aislamiento y procedimiento de recuperación documentados. Pendiente validación de proveedores. |
| N16 · Pruebas | VERIFIED | VERIFIED | DEMO-06.1 · N16 | Evidencia histórica en DEMO-06.1. Los resultados actuales se discriminan al inicio de este documento. |
| N17 · Plataformas | SCOPE_DECISION_REQUIRED | SCOPE_DECISION_REQUIRED | DEMO-06.1 · N17 | Android y Web compilados. Definir expectativa de iOS y probarla si aplica. |
| N18 · Portabilidad | PARTIAL | PARTIAL | DEMO-06.1 · N18 | Adaptadores de correo y archivos. Pendientes servicios de mapa y mensajería y comportamiento desconectado. |
| N19 · Privacidad | PARTIAL | PARTIAL | DEMO-06.1 · N19 | Revocación demográfica disponible. Pendiente custodia, ejercicio de derechos y retención de terceros. |
| N20 · Términos | MISSING | PARTIAL | DEMO-06.1 · N20 | Borrador académico DEMO-2026-01 accesible en registro y configuración. Aceptación versionada en clientes nuevos. Requiere revisión del propietario. |
