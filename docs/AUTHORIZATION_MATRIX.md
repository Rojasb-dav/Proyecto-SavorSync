# Matriz de autorización

## Acceso adicional DEMO-06.3

| Operación | Permiso y límite |
|---|---|
| Perfil institucional y sesiones | Moderador o administrador del sistema, solo sobre su propia cuenta. Sin cambio de cargo ni de identificadores. |
| Suspensiones | Consulta interna. Levantamiento anticipado exclusivo del administrador del sistema, justificado y auditado. Vencimiento y levantamiento no recuperan sesiones ni activan cuentas con bloqueo independiente conocido. |
| Establecimientos | Personal de moderación y sistema para revisar estados. La desactivación administrativa se reserva al administrador del sistema. El dueño mantiene la facultad de retirar su propio local. |
| Analítica y exportación comercial | Propietario autorizado. Grupo de comparación de al menos tres propietarios externos. Segmentos de cinco o más clientes distintos con consentimiento y citas completadas. |
| Actuaciones | Exportación interna con identificadores del reporte, justificación y cuenta institucional. No publicar archivos ni entregar notas internas al denunciante o al afectado. |
| Equipo e ingreso | Aviso al destinatario de la transición. Un empleado con agenda no valida ingresos. El código no concede permisos de local. |


## Cambios locales de DEMO-06.2

| Actor | Alcance y límite |
|---|---|
| Foodie titular | Consulta su código confirmado. Cambia o retira su consentimiento opcional. No accede a estadísticas individuales de terceros. |
| Invitado de un local | Decide sobre su membresía. Hasta aceptar no ve el aforo. |
| Miembro agenda | Lee la ocupación agregada de su establecimiento activo. |
| Miembro recepción | Además registra un único ingreso con código vigente. La baja bloquea consultas aunque el JWT siga vigente. |
| Propietario del local | Aforo, validación y administración del equipo solo en su establecimiento. No concede privilegios globales. |
| Moderador | Reportes, exportación restringida, advertencia y escalamiento. No resuelve casos escalados ni impone suspensión temporal. |
| Administrador del sistema | Resuelve escalados y puede suspender Foodies 24 horas. El vencimiento no reactiva las sesiones revocadas. |

Las membresías no cambian el rol JWT de Foodie. La baja de cuenta prevalece sobre el vencimiento de la sanción. El acceso de colaboradores no habilita listados de clientes. Los archivos de moderación se custodian como información interna.


Describe los permisos del código hasta DEMO-06 y su cobertura local. Las rutas sin autorización explícita se deniegan por defecto. Para los cuerpos HTTP, consultar los [contratos REST](API_CONTRACTS.md).

## DEMO-06.1 · operaciones locales V9

El administrador de restaurante debe ser titular del establecimiento para consultar, crear, desactivar, reactivar o retirar una promoción. La baja de eventos conserva el contrato anterior. La lista pública solo devuelve ofertas activas, vigentes y de restaurantes visibles. Las referencias cruzadas no conceden permisos. El cliente nunca decide la fecha de baja.

## DEMO-06 · comunicación

| Ruta bajo /api/v1 | Acceso | Condición |
|---|---|---|
| GET y PUT inbox/preferences | Cuatro roles activos | El principal determina tabla y propietario. Los empleados no registran push Android. Sin OTP configurable. |
| PUT y DELETE inbox/devices/{installation} | Foodie y administrador de restaurante | Exclusivamente cliente autenticado. Registro ligado a sesión, desvinculación propia. |
| POST sync/ticket y GET sync | Cuenta activa con sesión | Pase de 15 segundos, un uso. Origen explícito en navegador. Reevaluar sesión antes de emitir una señal y usar REST para el contenido. |
| GET notifications y PUT de lectura, DELETE individual o masivo | Cuatro roles | Bandejas de clientes y empleados separadas. No se selecciona otro destinatario. |
| PUT social/requests/{id} | Foodie receptor | Solo su propia solicitud entrante. El solicitante cancela mediante DELETE follows/{idDestino}. |

## Extensión móvil DEMO-03

| Ruta bajo /api/v1 | Acceso | Condición |
|---|---|---|
| GET posts con page, GET restaurants/{id}/promotions | Público | Solo contenido público vigente. La sesión permite ordenar el feed sin ampliar visibilidad. |
| GET favorites, PUT y DELETE favorites/{id} | Foodie | Solo la lista propia. Alta para local activo. |
| GET suggestions, POST reports | Foodie | Sin exponer correo o teléfono. Reportes de referencias públicas existentes. |
| PUT posts/{id} | Foodie | Autor, medios propios, plazo de edición independiente de la visibilidad. |
| DELETE posts/{id}/comments/{commentId} | Foodie | Autor, publicación visible y comentario activo del mismo post. |
| POST users/me/deactivate | Foodie | Identidad del principal. Revoca sesiones sin borrar el historial. |

Las escrituras requieren autenticación y rol Foodie. Se esperan 401 sin sesión y 403 por rol incorrecto. La prueba de integración móvil cubre un subconjunto de la matriz. Quedan por acreditar las cuentas privadas y las solicitudes de seguimiento.

## Roles y respuestas

- Visitante: sin credencial. Lee únicamente contenido que el servicio expone como público y activo.
- No verificado: el registro no emite JWT; no existe sesión normal hasta confirmar el correo. Un JWT histórico/inconsistente no recibe los roles efectivos.
- Foodie: cliente verificado. Puede efectuar operaciones sociales propias y crear reservas/PQRS para sí mismo.
- Restaurant admin: cuenta aprobada con rol efectivo; sólo gestiona establecimientos que le pertenecen.
- Moderador: empleado verificado con autoridad de moderación, limitada a las operaciones expresas.
- Admin sistema: empleado verificado con permisos de administración del sistema.
- Respuesta general: visitante en ruta protegida: 401; identidad válida con rol insuficiente: 403; recurso privado, inexistente, inactivo o no visible que se oculta: 404. Errores de validación conservan 4xx. OPTIONS /** está permitido para preflight.

## Endpoints

| Método y ruta | Visitante | No verificado | Foodie | Restaurant admin | Moderador | Admin sistema | Titularidad/estado y denegación | Respuesta autorizada | Pruebas |
|---|---|---|---|---|---|---|---|---|---|
| GET /actuator/health | Permitir | Permitir | Permitir | Permitir | Permitir | Permitir | Comprueba la base sin exponer detalles. | 200 UP o 503 DOWN | HealthControllerTest y arranque Docker local |
| POST /api/v1/auth/register | Permitir | Permitir | Permitir | Permitir | Permitir | Permitir | DTO acepta foodie o restaurant_admin; HTTP 202 sin JWT. Duplicados 409. | 202 | SessionMySqlTest, pruebas de identidad |
| POST /api/v1/auth/login | Permitir | Permitir | Permitir | Permitir | Permitir | Permitir | Sólo cuenta activa y correo verificado obtiene sesión; inválido 401/403. | 200 | SessionMySqlTest, AuthServiceSessionTest |
| POST /api/v1/auth/email/verification | Permitir | Permitir | Permitir | Permitir | Permitir | Permitir | HTTP 202. Requiere contraseña válida o desafío vigente de la identidad para renovar. Solicitudes sin prueba reciben cuerpo genérico. | 202 | SessionMySqlTest, EmailVerificationServiceTest |
| POST /api/v1/auth/email/verify | Permitir | Permitir | Permitir | Permitir | Permitir | Permitir | Challenge y código válido/no consumido; inválido o expirado 400. Sesión sólo tras verificar. | 200 | SessionMySqlTest, EmailVerificationServiceTest |
| GET /api/v1/auth/me, POST /api/v1/auth/logout | 401 | 403 | Permitir | Permitir | Permitir | Permitir | Sesión vigente de la propia cuenta. Perfil 200, logout 200 y revocación. | 200 | SessionMySqlTest, JwtAuthenticationFilterTest |
| POST /api/v1/auth/forgot-password, /api/v1/auth/reset-password | Permitir | Permitir | Permitir | Permitir | Permitir | Permitir | Respuesta de solicitud genérica; código asociado a propósito e identidad. El dueño de restaurante requiere aprobación previa. | 202 solicitud, 200 cambio | AuthServiceSessionTest, EmailVerificationServiceTest, SessionMySqlTest |
| POST /api/v1/auth/restaurant-recovery/requests/{id}/approve, /reject | 401 | 403 | 403 | 403 | Permitir | Permitir | Solo recuperaciones pendientes; ya decidida o cuenta desactivada al aprobar: 409. | 200 | SessionMySqlTest |
| GET /api/v1/posts, /api/v1/posts/user/{userId} | Público | Público | Permitir | Permitir | Permitir | Permitir | Sólo publicaciones visibles, vigentes y de cuentas activas; privadas/inactivas no se exponen. | 200 | AuthorizationMvcTest, SessionMySqlTest |
| GET /api/v1/posts/{postId}/comments | Público si post visible | Igual | Permitir | Permitir | Permitir | Permitir | Post no visible: 404 al visitante; comentarios activos únicamente. | 200 | AuthorizationMvcTest, SessionMySqlTest |
| POST /api/v1/posts, /api/v1/posts/{postId}/comments, /api/v1/posts/{postId}/like, POST/DELETE /api/v1/follows/{userId}, DELETE /api/v1/posts/{id} | 401 | 403 | Permitir | 403 | 403 | 403 | Escrituras sociales Foodie únicamente; autor desde sesión; baja lógica sólo por autor; destino visible/activo; respuesta vinculada a la misma publicación; 400 para autoseguimiento. | 201 publicación y comentario, 200 like/seguir/dejar de seguir, 204 borrado | AuthorizationMvcTest, SessionMySqlTest |
| GET /api/v1/restaurants, /api/v1/restaurants/{id} | Público | Público | Permitir | Permitir | Permitir | Permitir | Visita pública limitada a activos. El dueño y los roles internos pueden ver estados no públicos. Se excluyen locales dados de baja. | 200 | AuthorizationMvcTest |
| GET /api/v1/restaurants/{id}/menu | Público | Público | Permitir | Permitir | Permitir | Permitir | Visitantes y Foodies sólo en restaurantes activos. El dueño y los roles internos pueden consultar estados privados. La baja del local oculta también su menú. | 200 | AuthorizationMvcTest |
| POST /api/v1/restaurants, POST /api/v1/restaurants/{id}/menu, PUT /api/v1/restaurants/{id}, PUT /api/v1/restaurants/{id}/menu/{itemId}, DELETE /api/v1/restaurants/{id}/menu/{itemId} | 401 | 403 | 403 | Permitir con propiedad | 403 | 403 | Propietario activo y verificado. Se comprueba consistencia menú-restaurante. Ajeno: 403/404. Desactivado: 409. | 201 altas, 200 ediciones, 204 borrado | AuthorizationMvcTest |
| PUT /api/v1/restaurants/{id}/status | 401 | 403 | 403 | 403 | Permitir | Permitir | Moderación y sistema pueden cambiar el estado. La aprobación registra el empleado y exige propietario habilitado. Local dado de baja: 409. | 200 | AuthorizationMvcTest |
| DELETE /api/v1/restaurants/{id} | 401 | 403 | 403 | Permitir con propiedad | 403 | Permitir | Admin restaurante sólo su establecimiento. El local se oculta y se conservan sus dependencias. | 204 | SessionMySqlTest |
| GET /api/v1/users/{id}, GET /api/v1/users/username/{username} | Vista pública | Vista pública | Igual | Igual | Igual | Igual | DTO público evita datos privados; inactivos/no visibles ocultos. | 200 | AuthorizationMvcTest, UserServiceSessionTest |
| GET /api/v1/users | 401 | 403 | 403 | 403 | Permitir | Permitir | Lista completa sólo Moderador/Admin sistema. | 200 | AuthorizationMvcTest |
| PUT /api/v1/users/{id}, PUT /api/v1/users/{id}/avatar | 401 | 403 | Sólo self | Sólo self | 403 | 403 | Campos controlados; rol/verificación/estado no vienen del cliente. URL nueva debe pertenecer al dueño. | 200 | AuthorizationMvcTest, SessionMySqlTest |
| PUT /api/v1/users/{id}/status, PUT /api/v1/users/{id}/toggle-active | 401 | 403 | 403 | 403 | Permitir | Permitir | Sólo Moderador/Admin sistema; suspender revoca sesiones. | 200 | AuthorizationMvcTest, SessionMySqlTest |
| DELETE /api/v1/users/{id} | 401 | 403 | 403 | 403 | 403 | Permitir | Sólo Admin sistema. Desactiva y revoca sesiones sin borrar historial. | 204 | AuthorizationMvcTest, SessionMySqlTest |
| GET /api/v1/reservations | 401 | 403 | Propias | Restaurantes propios | 403 | 403 | No acepta identidad/restaurantId como autoridad; ajeno 403/404. | 200 | AuthorizationMvcTest |
| POST /api/v1/reservations | 401 | 403 | Permitir | 403 | 403 | 403 | Foodie activo y verificado, cliente desde JWT y restaurante activo bajo bloqueo. Si el local está desactivado, 409. | 201 | SessionMySqlTest |
| PUT /api/v1/reservations/{id} | 401 | 403 | Solo cancelar propias | Solo restaurante propio | 403 | 403 | Cuenta activa y verificada, titularidad revalidada bajo bloqueo. Ajena 404. Estado terminal o fuera de plazo 409. | 200 | SessionMySqlTest |
| GET /api/v1/notifications | 401 | 403 | Propias | Propias | Propias | Propias | La cuenta procede de la sesión. userId ajeno devuelve 403. Clientes y empleados consultan tablas separadas. | 200 | AuthorizationMvcTest, SessionMySqlTest |
| PUT /api/v1/notifications/{id}/read, DELETE /api/v1/notifications/{id} | 401 | 403 | Propia | Propia | Propia | Propia | ID y destinatario obligatorios. Ajeno 404. | 200 al marcar, 204 al borrar | AuthorizationMvcTest y ensayo local |
| PUT /api/v1/notifications/read-all, DELETE /api/v1/notifications | 401 | 403 | Propias | Propias | Propias | Propias | Nunca toman el destinatario del cuerpo. No resuelven solicitudes. | 200 | SessionMySqlTest para lectura masiva |
| POST /api/v1/sync/ticket | 401 | 403 | Sí | Sí | Sí | Sí | JWT y sesión elegible. Uso único y vencimiento en 15 s. | 200 | Ensayo WS local |
| GET /api/v1/sync (Upgrade) | 401 | Denegado | Propia | Propia | Propia | Propia | Pase emitido por servidor, rol, cuenta y sesión vigentes. No admite temas de otros recursos. | 101 | Dos clientes sintéticos y rechazo de repetición |
| POST /api/v1/notifications | 401 | 403 | 403 | 403 | 403 | Permitir | Sólo Admin sistema crea notificación por esta ruta. | 201 | AuthorizationMvcTest |
| GET /api/v1/pqrs | 401 | 403 | Propias | 403 | Permitir | Permitir | Foodie ve las propias; Moderador/Admin gestiona; userId ajeno se restringe en servicio. | 200 | AuthorizationMvcTest |
| POST /api/v1/pqrs | 401 | 403 | Permitir | 403 | 403 | 403 | Autor desde sesión Foodie. | 201 | AuthorizationMvcTest |
| PUT /api/v1/pqrs/{id} | 401 | 403 | 403 | 403 | Permitir | Permitir | Moderador/Admin cambia estado y respuesta. Las solicitudes de restaurante se reservan al Admin sistema. Las recuperaciones de contraseña no admiten este flujo: 409. | 200 | AuthorizationMvcTest |
| POST /api/v1/auth/restaurant-admin/request | 401 | 403 | Permitir | 403 | 403 | 403 | Foodie activo y verificado, cualquiera que haya sido su tipo de registro. Reutiliza la solicitud pendiente y conserva el rol efectivo. | 202 | SessionMySqlTest, IdentityWorkflowTest, MysqlPartialSchemaV33Test |
| POST /api/v1/auth/restaurant-admin/requests/{id}/approve | 401 | 403 | 403 | 403 | 403 | Permitir | Sólo Admin sistema; cambio de rol revoca sesiones anteriores. | 200 | SessionMySqlTest |
| POST /api/v1/auth/moderators | 401 | 403 | 403 | 403 | 403 | Permitir | Creación interna; correo aún debe verificarse. | 201 | SessionMySqlTest |
| POST /api/v1/files/upload | 401 | 403 | Permitir | Permitir | 403 | 403 | JPEG/PNG validado en servidor; límites de bytes/píxeles; asociación al propietario. | 201 | FileUploadP08Test, SessionMySqlTest |
| Cualquier ruta restante | Denegar | Denegar | Denegar | Denegar | Denegar | Denegar | SecurityConfig usa anyRequest().denyAll(). | — | AuthorizationMvcTest |

## Alcance de la evidencia

Hay pruebas negativas de roles internos frente a escrituras sociales, usuario no verificado, restaurante no aprobado y propiedad de perfiles/archivos; pruebas MySQL verifican registro–OTP–sesión, solicitud/aprobación, revocación y titularidad de archivos. Existen pruebas unitarias/MockMvc de reservas, PQRS y notificaciones. No se ejecutó una prueba combinatoria de cada celda ni E2E en Flutter Web/Android. Las filas sin caso específico son reglas inspeccionadas, no cobertura exhaustiva. No se afirman permisos efectivos en producción.

## DEMO-03.1 a DEMO-05 · MySQL local con V7

El filtro mantiene denegación por defecto. Ver [contratos y parámetros](API_CONTRACTS.md). En las lecturas protegidas por titularidad algunas consultas devuelven una lista vacía en vez de revelar la existencia del registro.

| Operación | Autorización | Evidencia o límite |
|---|---|---|
| Feed y comentarios | Solo publicación vigente de autor elegible y público o seguimiento aprobado. El autor mantiene acceso propio mientras no esté eliminada. | Prueba de rechazo, aceptación y pérdida de seguimiento. |
| /social/privacy y /social/requests | Foodie autenticado. La decisión afecta únicamente a una solicitud recibida por el principal. | Repetición, destinatario incorrecto, rechazo y aprobación. |
| /social/revisions | Foodie autor del contenido vigente | Otro usuario obtiene lista vacía. No hay recuperación por API. |
| /restaurants/{id}/details y /visit | Público sobre establecimiento activo. Visita solo incrementa un agregado. | Métrica orientativa, sin deduplicación de personas. |
| /business y subrutas, administración de carta | Administrador de restaurante con titularidad. La galería exige además registro propio del archivo. | Se ejercitaron denegaciones cruzadas para panel, carta, activo, oferta, métricas y exportación. |
| /staff | Moderador o administrador del sistema | Foodie rechazado. Resolución única por reporte. |
| /personnel y creación de moderador | Solo administrador del sistema. Edición limitada a nombre y actividad de moderadores. | Moderador rechazado. La desactivación invalida la sesión. |
| Historial PQRS | Titular o personal de plataforma. Actualización por empleado responsable o administrador del sistema. | Otra cuenta obtiene lista vacía. Se comprueban transiciones y el rechazo de cierre directo. |

No hay autorización para aplicar este esquema en proveedores externos. Las copias offline de contenido previamente público y las URL de proveedores ya compartidas no se invalidan de forma remota.
