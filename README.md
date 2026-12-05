# SavorSync

SavorSync, también llamado Foodies, es un proyecto de grado de Ingeniería de Software. Conecta a la comunidad gastronómica de Bogotá con restaurantes y contempla herramientas de gestión e inteligencia de negocios. El alcance académico abarca RF01–RF11, UC-01 a UC-14 y los requisitos no funcionales del manual técnico.

**V3.6-C es el candidato local. P0 sigue abierto.** La rama de trabajo es `fix/savorsync-remediation-v3`. El backend mantiene Java 17 y Spring Boot 4.1.3, actualiza JJWT y Cloudinary, acota la lectura de JSON y conserva TLS, Hibernate validate y Flyway desactivado en producción. El [informe V3.6-C](docs/audits/V3.6-C/IMPLEMENTACION_Y_EVIDENCIAS.md) documenta las verificaciones, el rendimiento y los bloqueantes de despliegue.

## Arquitectura y perfiles

- `mobile/` contiene el cliente Flutter para Android y Web. Web incluye los paneles de administración y moderación. iOS conserva el proyecto de plataforma y queda sin validar en macOS.
- `backend/backend/` contiene la API REST en Java 17 y Spring Boot, con JWT, BCrypt, sesiones persistidas y MySQL gestionado mediante Flyway. La API usa `/api/v1` y el chequeo de salud se publica en `/actuator/health`.
- La infraestructura prevista usa Render para el backend, Vercel para Web, Aiven para MySQL, Brevo HTTPS para correo y Cloudinary para imágenes JPEG/PNG con subida firmada desde el backend.
- Foodie realiza las operaciones sociales y puede solicitar administración desde su perfil. Restaurant admin gestiona sus establecimientos. Moderador tiene funciones expresas de revisión. Admin sistema gobierna cuentas, aprueba la elevación y revoca las sesiones anteriores de la cuenta elevada. La aprobación de la cuenta y la del establecimiento son independientes. Visitantes solo consultan recursos públicos y visibles. [Matriz de autorización](docs/AUTHORIZATION_MATRIX.md)
- El mapa conserva `flutter_map`, OpenStreetMap, `geolocator` y `latlong2`, con navegación externa por Google Maps y datos de restaurantes de la API. La sustitución tecnológica queda pendiente de aceptación académica para RF10. Google Sign-In sigue deshabilitado. FCM y WebSockets quedan en P1.14 y P1.13. La autenticación se mantiene en Spring Security/JWT.

## Desarrollo local

Usar Java 17 y el Gradle Wrapper en `backend/backend`. V3.3 se verificó con Flutter 3.41.9 y Dart 3.11.5. Antes de arrancar, crear un esquema de pruebas en una instancia MySQL local aislada con `utf8mb4` y `utf8mb4_unicode_ci`, y configurar `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD`, `APP_JWT_SECRET` y las demás variables aplicables. Habilitar Flyway para una base local nueva mediante `APP_FLYWAY_ENABLED=true`. El esquema histórico de 22 tablas incluye sentencias destructivas y se reserva como referencia o fixture desechable. [Configuración y variables](docs/INFRASTRUCTURE_CONFIGURATION.md) · [Esquema original](schema_foodies_db.sql)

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

Autorizar explícitamente `http://127.0.0.1:8081` en el CORS del backend local. Para Android debug, usar `10.0.2.2` en emulador o `adb reverse` con loopback en equipo físico. Configurar HTTPS para producción. [Configuración por cliente](docs/INFRASTRUCTURE_CONFIGURATION.md#clientes)

## Trazabilidad académica

La tabla indica avances y validaciones pendientes del alcance académico. Las referencias a P1 identifican trabajo futuro.

| ID | Capacidad y alcance | Evidencia o trabajo restante |
|---|---|---|
| RF01 | Registro diferenciado, perfil, OTP, recuperación y sesiones | Flujos de identidad y sesiones probados localmente. Queda validar entrega desde Spring y el recorrido en producción. P0.2, P0.4, P0.7. |
| RF02 | Reseñas de hasta 500 caracteres, 1–5 fotos, calificación, vista previa y edición en 24 h | Publicación y titularidad de imágenes cubiertas en P0. Queda completar la experiencia y las reglas de reseñas. P1.6, P1.13. |
| RF03 | Feed, búsquedas, filtros, mapa y 20 resultados por página | Catálogo y feed parciales. Paginación de publicaciones y restaurantes, búsqueda y mapa quedan pendientes. P1.15 y UC-03. |
| RF04 | Likes únicos, comentarios, seguidores y avisos | Controles de visibilidad y acciones por rol, con pendientes en contadores y sincronización. P1.6, P1.9. |
| RF05 | Restaurante, aprobación del local, menús, horarios y reservas | Solicitud de rol, titularidad y revocación comprobadas localmente. Quedan el ciclo operativo completo, disponibilidad y transiciones. P1.3–P1.6, P1.17. |
| RF06 | Moderación, empleados, penalizaciones y reportes | Alta administrativa y moderación con roles separados. Quedan sanciones y reportes. UC-10, sobre empleados de restaurante, requiere aclaración. P0.3, P1.16. |
| RF07 | Analítica, visitas, PDF/Excel y programación de reportes | Pendiente. La demografía requiere consentimiento explícito. P1.17. |
| RF08 | Centro de notificaciones, filtros y canales | Bandeja parcial. Quedan contrato Flutter, filtros y push. P1.8, P1.14. |
| RF09 | Radicación, estados, respuestas y avisos PQRS | Hay rutas de titularidad y roles. Quedan el recorrido de respuestas en Flutter y los avisos. P1.7, P1.14. |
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

Para los detalles originales de requisitos y casos de uso, consultar el plan maestro fijado en el [historial](VERSIONES_DEL_PROYECTO.md#archivo-de-documentos).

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

El propietario ya reportó comprobaciones independientes de TLS con el cliente MySQL, entrega Brevo y permisos acotados de Cloudinary. Antes del corte, queda aprobar y validar una remediación de las dependencias del runtime. Siguen pendientes la configuración efectiva de Render, el recorrido de la Preview de Vercel con el API_BASE_URL y CORS definitivos, y la promoción manual. [Procedimiento de corte y reversión](docs/PRODUCTION_DEPLOYMENT_RUNBOOK.md)

Además de P0, quedan pendientes el CRUD de restaurantes y menú, las reglas de disponibilidad y estado de reservas, los comentarios y sus contadores, la persistencia de favoritos e indicadores, el cotejo entre DTO y consumidores de notificaciones/PQRS y las pruebas de rendimiento, accesibilidad y consentimiento. Los hallazgos originales y sus estados a la fecha de cada auditoría se preservan en el [archivo histórico](VERSIONES_DEL_PROYECTO.md#archivo-de-documentos).

## Modelo relacional y política de eliminación

El [SQL académico](schema_foodies_db.sql) y V1 conservan las 22 tablas y los 32 vínculos originales de referencia. El esquema efectivo aplica V2–V6 y mantiene cuatro tablas adicionales más el historial Flyway. V6 sustituye la FK de comentarios por una FK compuesta y agrega tres FK de reportes, para un total de 35. `ddl-auto=validate` valida el mapeo del backend. El arranque normal conserva Flyway desactivado en producción.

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

- [Contratos REST](docs/API_CONTRACTS.md) y [matriz de autorización y pruebas](docs/AUTHORIZATION_MATRIX.md).
- [Compatibilidad del esquema parcial de Aiven](docs/AIVEN_SCHEMA_COMPATIBILITY.md) y [procedimiento de migración, respaldo y recuperación](docs/PRODUCTION_MIGRATION_RUNBOOK.md).
- [Configuración de infraestructura](docs/INFRASTRUCTURE_CONFIGURATION.md) y [procedimiento de despliegue y reversión](docs/PRODUCTION_DEPLOYMENT_RUNBOOK.md).

## Mantenimiento de la documentación

En cada iteración, actualizar este README con el estado técnico, funcional y académico vigente, y registrar en [VERSIONES_DEL_PROYECTO.md](VERSIONES_DEL_PROYECTO.md) la fecha, el commit o rango de referencia, los cambios, las decisiones, los resultados y las validaciones pendientes. Actualizar los contratos, permisos y procedimientos en su ubicación canónica de `docs/`. Evitar crear informes paralelos o duplicar contenido. Mantener únicamente los dos Markdown principales en la raíz, enlazar versiones anteriores mediante commits de Git y comprobar los enlaces antes del commit.
