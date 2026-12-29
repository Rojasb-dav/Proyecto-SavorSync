# Contratos REST de SavorSync

## DEMO-06.3 · ampliaciones de /api/v1

- Reservas conserva los métodos existentes. Los errores tipados incluyen `code` y `message`. `CAPACITY_EXCEEDED` puede incluir `available`. El cliente nunca confirma un cupo antes del éxito. Ingreso distingue `INVALID_CODE`, `TOO_EARLY`, `EXPIRED`, `NOT_CONFIRMED`, `CANCELLED`, `COMPLETED` y `ALREADY_USED`. Ventana de Bogotá desde 30 minutos antes hasta 30 minutos después, extremo final excluido.
- `GET /social/analytics-consent/terms` devuelve versión y segundos Unix de aceptación o valores nulos si no consta. El registro requiere `acceptedTerms=DEMO-2026-01`. El consentimiento de segmentación es independiente.
- `GET /staff/me` entrega perfil institucional, recuentos y sesiones propias sin token. `PUT /staff/me` recibe solo `name`. `PUT /staff/me/password` requiere `current` y `replacement`, consume la recuperación pendiente y revoca todas las sesiones. `DELETE /staff/me/sessions/{id}` solo afecta una sesión propia.
- `GET /staff/sanctions` entrega plazos y cierres. `PUT /staff/sanctions/{report}/lift` requiere administrador y `reason` de 1 a 500 caracteres. Una decisión repetida o tardía devuelve 409.
- `GET /staff/venues` devuelve locales y decisiones. `PUT /restaurants/{id}/status` recibe `status` y `decisionReason`, obligatorio salvo aprobación inicial. Una solicitud pendiente pasa a activo o a borrador para corrección. Un local activo puede pasar a suspendido y viceversa. Repetición devuelve 409. La baja administrativa es independiente.
- `GET /business/{id}/analytics` añade `bookings` por día de cita y estado, con cantidades, personas e ingresos. El indicador de reservas usa creación y excluye canceladas. Las descargas conservan el contrato de bytes PDF o XLSX. Informes programados almacenan PDF. Avisos internos añaden tipos `equipo` y `moderacion`.


## DEMO-06.2 · contrato local V10

Todas las rutas siguientes usan `/api/v1`. Los contratos V9 se conservan como referencia histórica. Registro público requiere `acceptedTerms` igual a `DEMO-2026-01`. La aceptación no habilita datos demográficos. El catálogo, OTP y los roles conservan su autenticación existente.

| Ruta | Operación y respuesta |
|---|---|
| GET /reservations | El titular ve `entryCode` sólo en reserva confirmada sin ingreso y antes del límite. `admitted` indica ingreso registrado. El QR contiene únicamente los 20 caracteres hexadecimales. |
| GET /business/{id}/capacity?day=AAAA-MM-DD | Aforo nullable y franjas por hora con reserved, available, projected, admitted y actual. Las horas sin actividad no generan filas. |
| PUT /business/{id}/capacity | seats entero 1 a 9999. 409 si compromete reservas existentes. |
| POST /business/{id}/admission | code opaco. Comprueba establecimiento, estado y ventana de Bogotá desde 30 minutos antes inclusive hasta 30 minutos después sin incluir el extremo. 409 ante referencia no utilizable. No enviar por URL. |
| GET y POST /business/{id}/team | Listado y bitácora o invitación por username, job y permission (agenda o recepcion). |
| PUT y DELETE /business/{id}/team/{client} | Editar cargo y permiso o desactivar. |
| GET /team y PUT /team/{id} | Membresías propias y decisión accept booleana. El rechazo retira el vínculo. |
| GET /team/{id}/capacity y POST /team/{id}/admission | Mismos parámetros y comprobación de membresía en cada operación. |
| GET, PUT y DELETE /social/analytics-consent | Estado, consentimiento explícito con consent=true y al menos un campo opcional age, zone o gender, o retirada con borrado. |
| GET /business/{id}/analytics | peers incluye medias de la categoría solo con tres dueños distintos ajenos al solicitante. La puntuación exige tres titulares con reseñas. audience agrupa por dimensión a partir de cinco clientes activos verificados con consentimiento actual y reserva completada. |
| GET /staff/export | from, to inclusivos de Bogotá, format pdf o xlsx, type y state opcionales. Máximo 2000 actuaciones por exportación. Fecha del evento o del reporte aún pendiente. Excluye correos, contenido y notas. |
| PUT /staff/{id} | Admite escalado a revisión del sistema y baneado para suspensión temporal de Foodie. Nota obligatoria. |

El panel de restaurante recibe replyHistory restringido a reseñas públicas visibles. PQRS administrativo incorpora customerLabel y agentLabel. PQRS y avisos exponen createdEpoch y la cronología incluye epoch en segundos. Usar estos instantes antes que los campos anteriores sin zona. El horario civil de reserva no se convierte dos veces. Los cambios WebSocket invalidan vistas y la consulta autorizada REST vuelve a resolver permisos.


## DEMO-06.1 · aceptación local V9

Bajo `/api/v1`, PUT `/reservations/{id}` acepta `estado` o `status` coincidentes. Foodie solo puede solicitar `cancelada` para una reserva propia. El titular del restaurante puede confirmar una pendiente futura, completar una confirmada desde su hora de inicio o cancelar. Solo se cancelan pendientes o confirmadas estrictamente futuras en hora de Bogotá. Una repetición devuelve 409 sin otra notificación. Identificador ajeno o inexistente 404, rol u operación prohibidos 403, estado desconocido o contradictorio 400. El calendario de ocupación suma pendientes y confirmadas. El historial conserva los cuatro estados. Un QR no sustituye la verificación del estado.

Bajo `/business/{id}/offers`, POST conserva el contrato. Título de 1 a 100 caracteres, descripción opcional, fechas ISO ordenadas, descuento positivo de hasta dos decimales inferior a 100 millones, `porcentaje` hasta 100 o `fijo`. Se permite valor cero para eventos. DELETE `/{item}` desactiva sin renovar el plazo al repetir. GET `/business/{id}` devuelve `offers` con `revision` UTC opaca, `remainingMs` y `eligible`. PUT `/{item}/reactivate?revision=…` solo admite una promoción vigente en la misma ventana abierta. DELETE `/{item}/archive?revision=…` retira una promoción inactiva y admite `legacy` para una inactiva sin fecha. Una revisión obsoleta no puede retirar una promoción reactivada. Retiro lógico sin borrado de filas ni medios. Respuestas 200, 403 por titularidad, 404 por elemento no asociado y 409 por conflicto. No hay nuevo canal de sincronización.

## DEMO-06 local sobre V8

Las rutas de esta sección se expresan bajo /api/v1.

- GET /inbox/preferences devuelve types, channels y preferences de la cuenta autenticada. Sin fila, la bandeja está activa y correo y push están desactivados. PUT /inbox/devices/{instalacion} crea activas las preferencias push de like, comentario, seguidor, reserva, respuesta_resena y pqrs solo si no existe la fila: nunca reactiva lo que la persona apagó. PUT /inbox/preferences acepta type, channel, enabled booleano y mutedUntil opcional en segundos Unix. Desconocidos y OTP se rechazan con 400. Las preferencias se aplican al crear avisos y se vuelven a comprobar al procesar entregas.
- PUT /inbox/devices/{installation} vincula una instalación Android (UUID aleatorio por cuenta) con la sesión vigente. El cuerpo contiene token. No enviar como parámetro de URL. Respuestas 200, 400 para entrada incorrecta, 409 por conflicto de propietario o huella y 503 sin clave local. DELETE en la misma ruta desvincula solo al titular. No hay operación pública de lectura del token.
- GET /notifications añade eventId, resource y resourceId opcionales. Los avisos históricos pueden carecer de vínculo. Los filtros cliente se aplican después del control de destinatario. PUT /notifications/read-all y PUT /notifications/{id}/read marcan lectura. DELETE /notifications o /notifications/{id} retira de la vista sin romper la cola. La navegación requiere una consulta autorizada al recurso y no otorga acceso por conocer el identificador.


- GET /social/privacy añade outgoing a privateAccount, incoming y following. La bandeja de solicitudes procede de solicitudes_seguimiento incluso si no existía un aviso anterior. POST /follows/{id} bloquea ambas cuentas y crea una sola solicitud privada y aviso. DELETE cancela o deja de seguir. PUT /social/requests/{solicitante}?approve=true o false solo admite al destinatario. Un aviso histórico no demuestra que la solicitud siga abierta.
- PUT /users/{id} admite privateAccount opcional en edición propia de Foodie. Al pasar a privada, se conservan seguidores y los nuevos necesitan aprobación. Al volver a pública se mantienen los seguidores y se cancelan las solicitudes entrantes sin conceder permisos en nombre del solicitante. El acceso a contenido público vuelve a ser elegible. PUT /social/privacy aplica la misma regla.
- La aplicación usa GET /pqrs para casos propios o cola interna, POST /pqrs para radicar y GET /pqrs/{id}/history para consultar. Un caso ajeno no devuelve historial. El cliente no puede editar. Las alertas internas no garantizan recepción por correo.
- POST /sync/ticket autenticado devuelve ticket de uso único con Cache-Control no-store. GET /sync requiere Upgrade y subprotocolos savorsync y el pase temporal. El único subprotocolo seleccionado es savorsync. No enviar JWT en query. Origen de navegador explícito y credencial obligatoria también en Android. Ante reutilización o revocación, denegar y volver a autenticar.
- El servidor compara proyecciones de datos confirmados cada 2,5 s y revalida la sesión por conexión. Solo envía ready o refresh. El cliente puede enviar ping. El canal no entrega datos privados ni permite elegir cuenta o recurso. Tras reconexión con espera creciente se vuelve a consultar REST. Este mecanismo no es una cola durable. Cambios que se compensan entre lecturas, campos fuera de la proyección y colisiones de firma pueden requerir refresco adicional. El visitante no abre socket.
- En modo visitante solo se conserva la primera página pública sin posición durante una hora. El cierre, la invalidación de sesión y cambios locales relevantes solicitan vaciarla. Un equipo desconectado puede conservar contenido que era público al descargarlo. No se garantiza revocación remota instantánea.


Flutter Web y Android comparten la base `/api/v1`, configurada mediante `API_BASE_URL`. Las rutas protegidas reciben `Authorization: Bearer <token>`. `X-Platform` declara la plataforma y no concede permisos. Con `mobile` explícito, `/auth/login` y `/auth/email/verify` solo abren sesión a cuentas `foodie`. Las demás reciben 403 «Esta cuenta se usa desde la aplicación web de SavorSync.». Sin encabezado no se aplica esta regla. La [matriz de autorización](AUTHORIZATION_MATRIX.md) especifica roles, titularidad, visibilidad y cobertura por ruta.

## Identidad, sesiones y archivos

| Método y ruta | Contrato actual | Seguridad / estado |
|---|---|---|
| POST `/auth/register` | Entrada `RegisterRequest`. 202 `RegistrationResponse` con `verificationRequired`, `challengeId`, `expiresInMs` y `requestedRole`. No crea sesión. | Público. sólo `foodie` y solicitud `restaurant_admin`. El tipo solicitado se conserva separado del rol efectivo. |
| POST `/auth/email/verification` | Reenvío validado. 202 `RegistrationResponse`. | Público y limitado por identidad/origen. No devuelve el código. |
| POST `/auth/email/verify` | `EmailVerificationRequest` con desafío y seis dígitos. AuthResponse sólo tras verificar y persistir sesión. Si el cliente es Foodie y pidió `restaurant_admin` al registrarse, la misma transacción deja una única solicitud PQRS `recibida`. Si el móvil verifica una cuenta de otro rol, el correo queda verificado y responde 403 sin sesión. | Público. Código de un solo uso. Un desafío inválido, vencido o sin identidad central coherente recibe 400. |
| POST `/auth/login` | Credenciales. 200 AuthResponse con Bearer y expiración positiva. | Cuenta activa, correo verificado e identidad central coincidente por tipo, ID, correo y nombre de usuario. La contraseña incorrecta, el exceso de 72 bytes UTF-8 o una identidad incoherente reciben 401. Las credenciales válidas de una cuenta inactiva o sin verificar reciben 403 sin sesión. |
| POST `/auth/forgot-password` | `ForgotPasswordRequest`. 202 con el mismo mensaje para cualquier correo. Una cuenta `restaurant_admin` activa no recibe el código: queda una única solicitud PQRS «Recuperación de contraseña de restaurante» y se avisa al personal. Con una aprobación de menos de 24 horas sin usar, el código sale directamente. | Público. no confirma si la cuenta existe ni su rol. |
| POST `/auth/restaurant-recovery/requests/{id}/approve` y `/reject` | 200 `Pqrs`, sin el código. Aprobar deja el caso `resuelta` y envía el código al correo del dueño, con 15 minutos desde el envío. Rechazar lo deja `cerrada` y avisa por correo. 404 si no es una recuperación, 409 si ya se decidió o, al aprobar, si la cuenta está desactivada. | ROLE_MODERADOR y ROLE_ADMIN_SISTEMA. Guarda quién decidió y cuándo. No consume límites de solicitud. Cambiar la contraseña cierra el caso. `POST` y `PUT /pqrs` rechazan este asunto. |
| POST `/auth/reset-password` | `ResetPasswordRequest` con email, código y contraseña nueva. 200, 400 si el desafío no es válido. | Código PASSWORD_RESET de un solo uso. revoca sesiones de esa identidad. |
| POST `/auth/restaurant-admin/request` | Descripción validada. 202 con solicitud PQRS. | Foodie activo y verificado, incluso si se registró como Foodie. Actualiza el tipo solicitado y reutiliza la solicitud pendiente. La aprobación del establecimiento es un proceso separado. |
| POST `/auth/restaurant-admin/requests/{id}/approve` | UserResponse. | ROLE_ADMIN_SISTEMA. promociona rol efectivo y revoca sesiones existentes. |
| POST `/files/upload` | multipart `file`. 201 `{url, publicId}`. | Cuenta activa/verificada. el servidor valida JPEG/PNG, MIME real, ≤10 MiB y ≤12 MP, sube a Cloudinary y registra propietario. El API secret no se incluye en Flutter. |
| GET `/auth/me` | 200 `UserResponse`. | Bearer vigente. Flutter restaura la sesión por esta ruta. |
| POST `/auth/logout` | 200 `{message}`. | Revoca la sesión del Bearer. |
| GET `/actuator/health` (fuera de `/api/v1`) | 200 `{"status":"UP"}` o 503 `{"status":"DOWN"}`. | Público, comprueba la base de datos. |

`AuthResponse` contiene `token`, `tokenType` (Bearer), `expiresInMs` y `user`. El servidor persiste la sesión antes de emitir la respuesta. El reenvío acepta email y contraseña desde login o un identificador vigente del desafío anterior. Una petición sin prueba válida recibe 202 genérico sin desafío ni rol. El reenvío autorizado conserva el tipo solicitado. Los empleados existentes siguen el flujo individual de verificación de su identidad interna.

Login y recuperación leen con bloqueo de escritura la misma fila de cuenta. La recuperación confirma el cambio de contraseña y la revocación de sesiones en la misma transacción. Flutter descarta el token rechazado por `/auth/me` con 401 o 403, y ofrece reintentar ante indisponibilidad conservando el token. Una lectura pública iniciada desde el modo visitante omite `Authorization`.

La carga usa Cloudinary firmado desde el backend y registra el propietario. La asociación autoriza el mismo recurso y propietario en reintentos, y rechaza reutilizaciones ajenas o arbitrarias. La aprobación de la cuenta y la publicación del restaurante son operaciones distintas.

## Recursos

### Usuarios y seguidores

| Método y ruta | Entrada | Respuesta de éxito declarada |
|---|---|---|
| GET `/users` | Bearer de moderación o administración | 200 `UserResponse[]` |
| GET `/users/{id}` | ID de cliente | 200 `UserResponse` |
| GET `/users/username/{username}` | Nombre de usuario | 200 `UserResponse` |
| PUT `/users/{id}` | `UpdateProfileRequest` | 200 `UserResponse` |
| PUT `/users/{id}/avatar` | `{avatarUrl}` | 200 `UserResponse` |
| PUT `/users/{id}/status` | ID de cliente | 200 `UserResponse` |
| PUT `/users/{id}/toggle-active` | ID de cliente | 200 `UserResponse` |
| DELETE `/users/{id}` | ID de cliente | 204, desactiva la cuenta y revoca sus sesiones |
| POST `/follows/{userId}` | ID de cuenta activa | 200 idempotente, 400 si es la misma cuenta |
| DELETE `/follows/{userId}` | ID destino | 200 vacío |


### Publicaciones, comentarios y likes

| Método y ruta | Entrada | Respuesta de éxito declarada |
|---|---|---|
| GET `/posts?page=0` | Página desde cero de 20 publicaciones públicas. Seguidos y favoritos primero, después fecha e ID descendentes. Sin parámetro se mantiene la lista compatible con los paneles. | 200 `PostDTO[]`, 400 página negativa |
| GET `/posts/user/{userId}` | ID de autor | 200 `PostDTO[]` |
| POST `/posts` | `PostDTO`, calificación entera entre 1 y 5 y `restaurantId` opcional de un local activo | 201 `PostDTO` |
| PUT `/posts/{id}` | Autor. `content` de 1 a 500, `rating` entero 1–5, `imageUrls` sustituye la galería con 0–5 URL distintas propias. Cada campo es opcional. Edición de borrador o antes de 24 h de publicación. | 204, 409 por plazo, 403/404 por permisos |
| PUT `/posts/{id}` | Transición independiente con `status` publicada u oculta. El autor controla la visibilidad de una publicación, sin levantar medidas de moderación. | 204 |
| DELETE `/posts/{id}` | ID de publicación propia | 204, baja lógica. Pendiente respaldo y purga. |
| DELETE `/posts/{id}/comments/{commentId}` | Solo autor del comentario activo sobre contenido visible | 204, 404 si no corresponde |
| GET `/favorites` y PUT/DELETE `/favorites/{restaurantId}` | Desde la sesión Foodie. Operaciones idempotentes por par. | 200 lista de ID o 204 |
| GET `/restaurants/{id}/promotions` | Público. Solo ofertas activas vigentes del local activo. | 200 lista de objetos con titulo, descripcion, tipo_descuento, valor_descuento y fecha_fin |
| GET `/suggestions` | Foodies verificados y activos aún no seguidos, excepto el solicitante | 200 hasta 20 pares de id y username |
| POST `/reports` | type (comentario, publicacion o restaurante), id, reason y detail opcional. Autor desde sesión. | 201 |
| POST `/users/me/deactivate` | Solo Foodie. Baja lógica propia con revocación | 204 |
| GET `/posts/{postId}/comments` | ID publicación | 200 `CommentDTO[]`, 404 |
| POST `/posts/{postId}/comments` | `content` o `contenido`, `parentId` opcional de la misma publicación | 201 `CommentDTO`, 400 si el padre es inválido, 404 si la publicación no está visible |
| POST `/posts/{postId}/like` | ID publicación | 200 vacío, 404 |


En DEMO-03 el alta de reseña acepta `status=borrador` o publicación y conserva `imageUrl` como primera foto junto a `imageUrls`. La respuesta incluye `publicVisible` y `status`. Ocultar como autor cambia la visibilidad, mientras que el estado de moderación oculta o en revisión impide la republicación. Cada comentario incluye `parentId` y admite 200 caracteres, con raíz y dos niveles de respuesta. Los agregados de catálogo se calculan con reseñas públicas vigentes de cuentas elegibles por identificador de restaurante.

### Extensión académica local DEMO-03.1 a DEMO-05

Todas las rutas siguientes tienen prefijo `/api/v1`. Requieren V7 local. Los identificadores de usuario, propietario y empleado se resuelven desde el principal. Una lectura de historial de otro autor o cliente no devuelve filas.

| Actor | Contrato | Resultado |
|---|---|---|
| Foodie | GET y PUT /social/privacy?enabled=true o false | GET devuelve privacidad, entradas y seguidos. PUT cambia privacidad sin expulsar a seguidores existentes. |
| Foodie | POST y DELETE /follows/{cliente}, PUT /social/requests/{solicitante}?approve=true o false | Seguimiento público o solicitud única. Solo el destinatario puede resolver. DELETE cancela o deja de seguir. |
| Autor | GET /social/revisions/{publicacion} | Versiones anteriores con texto, nota, fecha y fotos JSON ordenables por orden. Sin contenido tras la baja. |
| Lectura | GET /posts?page=0&lat=…&lng=… | Página de 20, ambos parámetros de ubicación opcionales como par. Prioriza seguidos, favoritos, proximidad aproximada y fecha. |
| Público | GET /restaurants/{id}/details y POST /restaurants/{id}/visit | Horarios, galería y respuestas públicas. El evento solo incrementa el contador del local activo. No es un visitante único ni una transacción comercial. |
| Propietario | GET /business/{id}, PUT /business/{id}/hours | Agenda, historial de menú, horarios, reseñas, respuestas, galería y ofertas. Horarios con day 0–6 desde domingo o date ISO, opens, closes, closed. Prevalece la fecha especial. |
| Propietario | POST /business/{id}/offers, DELETE /business/{id}/offers/{item} | Alta y desactivación. title, description, start, end, kind porcentaje o fijo, value, event. |
| Propietario | POST /business/{id}/gallery, DELETE /business/{id}/gallery/{item}, PUT /business/{id}/reviews/{post} | Vincula una URL del registro propio, desvincula la foto o guarda respuesta pública en text. |
| Propietario | POST /restaurants, PUT /restaurants/{id}, POST /restaurants/{id}/menu y PUT o DELETE /restaurants/{id}/menu/{item} | Altas y cambios independientes. imageUrl requiere activo del propietario. name, price, category e isAvailable corresponden al plato. |
| Propietario | GET /business/{id}/analytics o /export | from y to inclusivos ISO. Export requiere format pdf o xlsx. archive=true recupera el PDF generado del intervalo. El comparativo usa los días inmediatamente anteriores de igual duración. |
| Propietario | PUT /business/{id}/schedule?frequency=semanal, mensual u off | Primera generación desde el día siguiente. Se guarda el PDF en MySQL, sin correo. |
| Empleados | GET /staff y PUT /staff/{reporte} | Métricas globales, cola e historial. Acción en action y nota obligatoria en note. Repetir resolución devuelve 409. |
| Sistema | GET /personnel y PUT /personnel/{id} | Moderadores internos. name y active. Sin reasignación de roles. Se conserva POST /auth/moderators. |
| Cliente o empleado | GET /pqrs/{id}/history | El UUID es el radicado. GET del cliente restringido al titular. PUT /pqrs/{id} sigue recibida → en_gestion → resuelta → cerrada. El empleado se asigna al gestionar y la resolución exige respuesta. |

Los indicadores agregan actividad vigente. Reservas por fecha de creación sin canceladas, favoritos y likes aún existentes, comentarios activos y reseñas públicas de cuentas públicas habilitadas. El promedio sin reseñas es nulo. No se deducen atributos demográficos ni se envían notificaciones externas.

### Restaurantes y menú

| Método y ruta | Entrada | Respuesta de éxito declarada |
|---|---|---|
| GET `/restaurants` | Bearer opcional | 200 `Restaurant[]` |
| GET `/restaurants/{id}` | ID restaurante | 200 `Restaurant`, 404 |
| POST `/restaurants` | Nombre, dirección, categoría y campos descriptivos | 201 `Restaurant` en estado pendiente, propietario derivado de la sesión |
| PUT `/restaurants/{id}/status` | Entidad `Restaurant` con `status` | 200 `Restaurant` |
| DELETE `/restaurants/{id}` | ID de restaurante propio o supervisado por Admin sistema | 204, desactiva y conserva las dependencias |
| GET `/restaurants/{id}/menu` | ID restaurante | 200 `MenuItem[]` |
| POST `/restaurants/{id}/menu` | Entidad `MenuItem` | 201 `MenuItem` |


### Reservas

| Método y ruta | Entrada | Respuesta de éxito declarada |
|---|---|---|
| GET `/reservations` | `userId?`, `restaurantId?` | 200 `ReservationDTO[]` |
| POST `/reservations` | Restaurante, fecha, hora y número de personas | 201 `ReservationDTO`, 400 para entrada inválida, 409 si el local no está activo o el horario no admite la reserva |
| PUT `/reservations/{id}` | `estado` o `status` | 200 `ReservationDTO`, 400 para estado inválido y 409 para una reserva cerrada |


### PQRS, notificaciones y archivos

| Método y ruta | Entrada | Respuesta de éxito declarada |
|---|---|---|
| GET `/pqrs` | Bearer vigente, `userId?` | 200 `Pqrs[]` |
| POST `/pqrs` | Entidad `Pqrs` | 200 `Pqrs` |
| PUT `/pqrs/{id}` | Entidad parcial con `estado`, `respuesta` | 200 `Pqrs` |
| GET `/notifications` | `userId?` debe coincidir con sesión. Bandeja por tipo de cuenta | 200 con id, clienteId o userId, type, title, body, read y createdAt |
| POST `/notifications` | Entidad `Notification`, solo administrador del sistema | 201 `Notification` |
| PUT `/notifications/read-all` | Todas las propias | 200 |
| DELETE `/notifications` | Limpiar bandeja propia, previa confirmación visual | 200 |
| PUT `/notifications/{id}/read` | ID notificación | 200 `Notification`, 404 |
| DELETE `/notifications/{id}` | ID notificación | 204, 404 |

Los perfiles ocultan datos de contacto a terceros salvo vistas administrativas autorizadas. Reservas usa los estados `pendiente`, `confirmada`, `cancelada` y `completada`. Los restaurantes usan `pendiente`, `activo` y `suspendido`. PQRS usa `peticion`, `queja`, `reclamo` y `sugerencia`, con estados `recibida`, `en_gestion`, `resuelta` y `cerrada`.

## Errores y límites del contrato

Los errores sanitizados incluyen `status`, `code`, `message` y `timestamp`. Se distinguen autenticación (401), permisos (403), recurso no visible o inexistente (404), conflicto (409), tamaño (413), cuota (429) e indisponibilidad (503). Los OTP y secretos quedan fuera de las respuestas. El JWT solo aparece en la respuesta de autenticación prevista.

Consultar los [pendientes vigentes](../README.md#hallazgos-y-validaciones-pendientes) antes de asumir soporte para cualquier llamada Flutter sin equivalente confirmado. Los problemas históricos de DTO y consumidores se conservan en el [historial de versiones](../VERSIONES_DEL_PROYECTO.md).
