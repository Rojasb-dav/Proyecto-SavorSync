# Matriz web de DEMO-06.3 · 17.7 y continuación del 23/12/2026

Cada fila representa una aserción por canal o un alcance pendiente. Las filas de distintos canales corroboran un mismo proceso y no son funcionalidades distintas. Las consultas y documentos se contrastaron a partir de los resultados transcritos en CONTRASTES_23.md y AMPLIACION_23.md. SIM corresponde a Java y dobles de DB y de entrega. PASS en un rechazo significa que el rechazo esperado se produjo. Las horas de JSONL están en UTC.

Se conserva el último ensayo por criterio entre reintentos de interfaz y respuestas de programación. Una interrupción de login se vincula al reintento de ese perfil. Se mantiene por separado el fallo aislado Y de autenticación posterior. Los intentos desplazados siguen abajo y en sus ficheros originales. Los registros de UX-95 y UX-105 del día 22 forman parte del acumulado.

Canal | Aprobadas | Fallidas | Bloqueadas | Pendientes
---|---:|---:|---:|---:
API | 251 | 4 | 0 | 0
WEB | 56 | 8 | 0 | 0
MySQL | 22 | 0 | 0 | 0
Archivo | 5 | 0 | 0 | 0
Simulación | 4 | 2 | 0 | 0
Total | 338 | 14 | 0 | 12

## Matriz consolidada

ID | Canal | Estado | Comprobación | Esperado | Obtenido | Evidencia
---|---|---|---|---|---|---
17.7.01 | API | PASS | GET /restaurants | 200 | 200 | venue-1797954278568.jsonl L1
17.7.02 | API | PASS | suspendido fuera del catálogo | true | true | venue-1797954278568.jsonl L2
17.7.03 | API | PASS | PUT /restaurants/{id}/status | 403 | 403 | venue-1797954278568.jsonl L3
17.7.04 | API | PASS | PUT /restaurants/{id}/status | 400 | 400 | venue-1797954278568.jsonl L4
17.7.05 | API | PASS | PUT /restaurants/{id}/status | 200 | 200 | venue-1797954278568.jsonl L5
17.7.06 | API | PASS | descripción y nombre conservados | true | true | venue-1797954278568.jsonl L6
17.7.07 | API | PASS | PUT /restaurants/{id}/status | 409 | 409 | venue-1797954278568.jsonl L7
17.7.08 | API | PASS | bitácora +1 y aprobación original | true | true | venue-1797954278568.jsonl L8
17.7.09 | API | PASS | catálogo público | true | true | venue-1797954278568.jsonl L9
17.7.10 | API | PASS | GET /notifications | 200 | 200 | venue-1797954278568.jsonl L10
17.7.11 | API | FAIL | UX-105 | true | false | venue-1797954278568.jsonl L11
17.7.12 | API | FAIL | UX-95 | true | false | venue-1797954278568.jsonl L12
17.7.13 | API | PASS | PUT /restaurants/{id} | 200 | 200 | venue-1797954278568.jsonl L13
17.7.14 | API | PASS | edición y lectura pública | true | true | venue-1797954278568.jsonl L14
Z.auth | WEB | PASS | login mediante formulario | true | true | scroll-1798035764774.jsonl L1
Y.js | WEB | PASS | pageerror; destinos externos bloqueados 0 | 0 | 0 | ticket-1798035837169.jsonl L2
K.auth | WEB | PASS | login mediante formulario | true | true | pqrsview-1798035930476.jsonl L1
D.M.role | WEB | PASS | moderador sin alta de funcionarios | true | true | form-1798034844561.jsonl L21
D.M.small | WEB | PASS | ancho 840 sin desplazamiento del documento | true | true | form-1798034844561.jsonl L22
D.M.profile | WEB | PASS | acceso a perfil de moderador | true | true | form-1798034844561.jsonl L23
K.js | WEB | PASS | pageerror; destinos externos bloqueados 0 | 0 | 0 | pqrsview-1798035930476.jsonl L5
REG.qa | API | PASS | POST /auth/register | 202 | 202 | cases-1798034667198.jsonl L1
OTP.qa | API | PASS | POST /auth/email/verify | 200 | 200 | cases-1798034667198.jsonl L2
REG.qb | API | PASS | POST /auth/register | 202 | 202 | cases-1798034667198.jsonl L3
OTP.qb | API | PASS | POST /auth/email/verify | 200 | 200 | cases-1798034667198.jsonl L4
Q.asunto | API | PASS | POST /pqrs | 400 | 400 | cases-1798034667198.jsonl L5
Q.descripcion | API | PASS | POST /pqrs | 400 | 400 | cases-1798034667198.jsonl L6
Q.tipo | API | PASS | POST /pqrs | 400 | 400 | cases-1798034667198.jsonl L7
Q.new | API | PASS | POST /pqrs | 201 | 201 | cases-1798034667198.jsonl L8
Q.self | API | PASS | titular y estado inicial protegidos | true | true | cases-1798034667198.jsonl L9
Q.private | API | PASS | separación entre clientes | true | true | cases-1798034667198.jsonl L10
Q.scope | API | PASS | GET /pqrs | 403 | 403 | cases-1798034667198.jsonl L11
Q.staff | API | PASS | bandeja moderador | true | true | cases-1798034667198.jsonl L12
Q.foodie | API | PASS | PUT /pqrs/{id} | 403 | 403 | cases-1798034667198.jsonl L13
Q.local | API | PASS | PUT /pqrs/{id} | 403 | 403 | cases-1798034667198.jsonl L14
Q.skip | API | PASS | PUT /pqrs/{id} | 409 | 409 | cases-1798034667198.jsonl L15
Q.double | API | PASS | asignaciones simultáneas | 200,409 | 200,409 | cases-1798034667198.jsonl L16
Q.blank | API | PASS | PUT /pqrs/{id} | 400 | 400 | cases-1798034667198.jsonl L17
Q.answer | API | PASS | PUT /pqrs/{id} | 200 | 200 | cases-1798034667198.jsonl L18
Q.close | API | PASS | PUT /pqrs/{id} | 200 | 200 | cases-1798034667198.jsonl L19
Q.reopen | API | PASS | PUT /pqrs/{id} | 409 | 409 | cases-1798034667198.jsonl L20
Q.detail | API | PASS | GET /pqrs/{id}/history | 200 | 200 | cases-1798034667198.jsonl L21
Q.history | API | PASS | cuatro estados y conservación de respuesta | true | true | cases-1798034667198.jsonl L22
Q.cross | API | PASS | historial ajeno no visible | true | true | cases-1798034667198.jsonl L23
N.pqrs | API | PASS | avisos de cada transición y gramática | true | true | cases-1798034667198.jsonl L24
N.staff | API | PASS | aviso administrativo dirigido | true | true | cases-1798034667198.jsonl L25
N.scope | API | PASS | GET /notifications | 403 | 403 | cases-1798034667198.jsonl L26
N.noRead | API | PASS | PUT /notifications/{id}/read | 404 | 404 | cases-1798034667198.jsonl L27
N.noDelete | API | PASS | DELETE /notifications/{id} | 404 | 404 | cases-1798034667198.jsonl L28
N.read | API | PASS | PUT /notifications/{id}/read | 200 | 200 | cases-1798034667198.jsonl L29
N.readAgain | API | PASS | solo una marcada | true | true | cases-1798034667198.jsonl L30
N.delete | API | PASS | DELETE /notifications/{id} | 204 | 204 | cases-1798034667198.jsonl L31
N.gone | API | PASS | archivo individual fuera de historial visible | true | true | cases-1798034667198.jsonl L32
N.markAll | API | PASS | PUT /notifications/read-all | 200 | 200 | cases-1798034667198.jsonl L33
N.counter | API | PASS | sin pendientes | true | true | cases-1798034667198.jsonl L34
N.archiveAll | API | PASS | DELETE /notifications | 200 | 200 | cases-1798034667198.jsonl L35
N.empty | API | PASS | archivo colectivo de la cuenta desechable | true | true | cases-1798034667198.jsonl L36
V.name | API | PASS | POST /restaurants | 400 | 400 | work-1798034709983.jsonl L1
V.category | API | PASS | POST /restaurants | 400 | 400 | work-1798034709983.jsonl L2
V.address | API | PASS | POST /restaurants | 400 | 400 | work-1798034709983.jsonl L3
V.new | API | PASS | POST /restaurants | 201 | 201 | work-1798034709983.jsonl L4
V.owner | API | PASS | PUT /restaurants/{id}/status | 403 | 403 | work-1798034709983.jsonl L5
V.empty | API | PASS | PUT /restaurants/{id}/status | 400 | 400 | work-1798034709983.jsonl L6
V.long | API | PASS | PUT /restaurants/{id}/status | 400 | 400 | work-1798034709983.jsonl L7
V.reject | API | PASS | PUT /restaurants/{id}/status | 200 | 200 | work-1798034709983.jsonl L8
V.save | API | PASS | PUT /restaurants/{id} | 200 | 200 | work-1798034709983.jsonl L9
V.auto | API | PASS | reenvío automático | true | true | work-1798034709983.jsonl L10
V.double | API | PASS | decisiones simultáneas | 200,409 | 200,409 | work-1798034709983.jsonl L11
V.other | API | PASS | PUT /restaurants/{id} | 403 | 403 | work-1798034709983.jsonl L12
V.dashboard | API | PASS | GET /business/{id} | 403 | 403 | work-1798034709983.jsonl L13
V.capacity | API | PASS | PUT /business/{id}/capacity | 200 | 200 | work-1798034709983.jsonl L14
V.hoursBad | API | PASS | PUT /business/{id}/hours | 400 | 400 | work-1798034709983.jsonl L15
V.hours | API | PASS | PUT /business/{id}/hours | 200 | 200 | work-1798034709983.jsonl L16
V.holiday | API | PASS | PUT /business/{id}/hours | 200 | 200 | work-1798034709983.jsonl L17
V.agenda | API | PASS | PUT /business/{id}/capacity | 403 | 403 | work-1798034709983.jsonl L18
V.menuBad | API | PASS | POST /restaurants/{id}/menu | 400 | 400 | work-1798034709983.jsonl L19
V.menu | API | PASS | POST /restaurants/{id}/menu | 201 | 201 | work-1798034709983.jsonl L20
V.cross | API | PASS | PUT /restaurants/{id}/menu/{id} | 403 | 403 | work-1798034709983.jsonl L21
V.edit | API | PASS | PUT /restaurants/{id}/menu/{id} | 200 | 200 | work-1798034709983.jsonl L22
V.hidden | API | PASS | plato no disponible | true | true | work-1798034709983.jsonl L23
V.show | API | PASS | PUT /restaurants/{id}/menu/{id} | 200 | 200 | work-1798034709983.jsonl L24
V.persist | API | PASS | menú, precio y categoría | true | true | work-1798034709983.jsonl L25
V.wrongDiscount | API | PASS | POST /business/{id}/offers | 400 | 400 | work-1798034709983.jsonl L26
V.offer | API | PASS | POST /business/{id}/offers | 201 | 201 | work-1798034709983.jsonl L27
V.publicOffer | API | PASS | promoción pública | true | true | work-1798034709983.jsonl L28
V.suspend | API | PASS | PUT /restaurants/{id}/status | 200 | 200 | work-1798034709983.jsonl L29
V.menuBlocked | API | PASS | GET /restaurants/{id}/menu | 404 | 404 | work-1798034709983.jsonl L30
V.offerBlocked | API | PASS | oferta invisible en suspensión | true | true | work-1798034709983.jsonl L31
V.editPaused | API | PASS | PUT /restaurants/{id} | 200 | 200 | work-1798034709983.jsonl L32
V.hiddenVenue | API | PASS | sigue suspendido | true | true | work-1798034709983.jsonl L33
V.resume | API | PASS | PUT /restaurants/{id}/status | 200 | 200 | work-1798034709983.jsonl L34
V.noDelete | API | PASS | DELETE /restaurants/{id} | 403 | 403 | work-1798034709983.jsonl L35
V.deactivate | API | PASS | DELETE /restaurants/{id} | 204 | 204 | work-1798034709983.jsonl L36
V.publicGone | API | PASS | GET /restaurants/{id} | 404 | 404 | work-1798034709983.jsonl L37
V.noEdit | API | PASS | PUT /restaurants/{id} | 409 | 409 | work-1798034709983.jsonl L38
V.noResume | API | PASS | PUT /restaurants/{id}/status | 409 | 409 | work-1798034709983.jsonl L39
V.deniedMenu | API | PASS | POST /restaurants/{id}/menu | 409 | 409 | work-1798034709983.jsonl L40
V.history | API | PASS | historial de cinco decisiones tras baja | true | true | work-1798034709983.jsonl L41
REG.writer | API | PASS | POST /auth/register | 202 | 202 | review-1798034732457.jsonl L1
OTP.writer | API | PASS | POST /auth/email/verify | 200 | 200 | review-1798034732457.jsonl L2
REG.viewer | API | PASS | POST /auth/register | 202 | 202 | review-1798034732457.jsonl L3
OTP.viewer | API | PASS | POST /auth/email/verify | 200 | 200 | review-1798034732457.jsonl L4
C.post0 | API | PASS | POST /posts | 201 | 201 | review-1798034732457.jsonl L5
C.report0 | API | PASS | POST /reports | 201 | 201 | review-1798034732457.jsonl L6
C.empty | API | PASS | PUT /staff/{id} | 400 | 400 | review-1798034732457.jsonl L7
C.blank | API | PASS | PUT /staff/{id} | 400 | 400 | review-1798034732457.jsonl L8
C.long | API | PASS | PUT /staff/{id} | 400 | 400 | review-1798034732457.jsonl L9
C.author | API | PASS | PUT /staff/{id} | 403 | 403 | review-1798034732457.jsonl L10
C.restaurant | API | PASS | PUT /staff/{id} | 403 | 403 | review-1798034732457.jsonl L11
C.aprobado | API | PASS | PUT /staff/{id} | 200 | 200 | review-1798034732457.jsonl L12
C.repeat0 | API | PASS | PUT /staff/{id} | 409 | 409 | review-1798034732457.jsonl L13
C.visibility0 | API | PASS | visibilidad para otro Foodie tras aprobado | true | true | review-1798034732457.jsonl L14
C.post1 | API | PASS | POST /posts | 201 | 201 | review-1798034732457.jsonl L15
C.report1 | API | PASS | POST /reports | 201 | 201 | review-1798034732457.jsonl L16
C.advertido | API | PASS | PUT /staff/{id} | 200 | 200 | review-1798034732457.jsonl L17
C.repeat1 | API | PASS | PUT /staff/{id} | 409 | 409 | review-1798034732457.jsonl L18
C.visibility1 | API | PASS | visibilidad para otro Foodie tras advertido | true | true | review-1798034732457.jsonl L19
C.post2 | API | PASS | POST /posts | 201 | 201 | review-1798034732457.jsonl L20
C.report2 | API | PASS | POST /reports | 201 | 201 | review-1798034732457.jsonl L21
C.oculto | API | PASS | PUT /staff/{id} | 200 | 200 | review-1798034732457.jsonl L22
C.repeat2 | API | PASS | PUT /staff/{id} | 409 | 409 | review-1798034732457.jsonl L23
C.visibility2 | API | PASS | visibilidad para otro Foodie tras oculto | true | true | review-1798034732457.jsonl L24
C.post3 | API | PASS | POST /posts | 201 | 201 | review-1798034732457.jsonl L25
C.report3 | API | PASS | POST /reports | 201 | 201 | review-1798034732457.jsonl L26
C.eliminado | API | PASS | PUT /staff/{id} | 200 | 200 | review-1798034732457.jsonl L27
C.repeat3 | API | PASS | PUT /staff/{id} | 409 | 409 | review-1798034732457.jsonl L28
C.visibility3 | API | PASS | visibilidad para otro Foodie tras eliminado | true | true | review-1798034732457.jsonl L29
C.post4 | API | PASS | POST /posts | 201 | 201 | review-1798034732457.jsonl L30
C.report4 | API | PASS | POST /reports | 201 | 201 | review-1798034732457.jsonl L31
C.escalado | API | PASS | PUT /staff/{id} | 200 | 200 | review-1798034732457.jsonl L32
C.reason | API | PASS | motivo visible al sistema | true | true | review-1798034732457.jsonl L33
C.escalationNotice | API | PASS | una notificación por escalamiento | true | true | review-1798034732457.jsonl L34
C.resolvedByMod | API | PASS | PUT /staff/{id} | 409 | 409 | review-1798034732457.jsonl L35
C.resolvedByAdmin | API | PASS | PUT /staff/{id} | 200 | 200 | review-1798034732457.jsonl L36
C.repeat4 | API | PASS | PUT /staff/{id} | 409 | 409 | review-1798034732457.jsonl L37
C.visibility4 | API | PASS | visibilidad para otro Foodie tras escalado | true | true | review-1798034732457.jsonl L38
C.post5 | API | PASS | POST /posts | 201 | 201 | review-1798034732457.jsonl L39
C.report5 | API | PASS | POST /reports | 201 | 201 | review-1798034732457.jsonl L40
C.modBan | API | PASS | PUT /staff/{id} | 403 | 403 | review-1798034732457.jsonl L41
C.baneado | API | PASS | PUT /staff/{id} | 200 | 200 | review-1798034732457.jsonl L42
C.repeat5 | API | PASS | PUT /staff/{id} | 409 | 409 | review-1798034732457.jsonl L43
C.revoked | API | PASS | GET /notifications | 401 | 401 | review-1798034732457.jsonl L44
C.banLogin | API | PASS | POST /auth/login | 401,403 | 403 | review-1798034732457.jsonl L45
C.noLift | API | PASS | PUT /staff/sanctions/{id}/lift | 403 | 403 | review-1798034732457.jsonl L46
C.noToggle | API | PASS | PUT /users/{id}/status | 409 | 409 | review-1798034732457.jsonl L47
C.liftBlank | API | PASS | PUT /staff/sanctions/{id}/lift | 400 | 400 | review-1798034732457.jsonl L48
C.lift | API | PASS | PUT /staff/sanctions/{id}/lift | 200 | 200 | review-1798034732457.jsonl L49
C.liftAgain | API | PASS | PUT /staff/sanctions/{id}/lift | 409 | 409 | review-1798034732457.jsonl L50
C.noRestore | API | PASS | GET /notifications | 401 | 401 | review-1798034732457.jsonl L51
C.notices | API | PASS | tres avisos sin denunciante ni nota | true | true | review-1798034732457.jsonl L52
C.list | API | PASS | GET /users | 200 | 200 | review-1798034732457.jsonl L53
C.active | API | PASS | cuenta activa tras levantar sanción | true | true | review-1798034732457.jsonl L54
C.disable | API | PASS | PUT /users/{id}/status | 200 | 200 | review-1798034732457.jsonl L55
C.inactive | API | PASS | GET /notifications | 401 | 401 | review-1798034732457.jsonl L56
C.activate | API | PASS | PUT /users/{id}/status | 200 | 200 | review-1798034732457.jsonl L57
C.old | API | PASS | GET /notifications | 401 | 401 | review-1798034732457.jsonl L58
C.history | API | PASS | 7 actuaciones en 6 casos | true | true | review-1798034732457.jsonl L59
C.metrics | API | PASS | delta de resolución y actuaciones | true | true | review-1798034732457.jsonl L60
S.modCreate | API | PASS | POST /auth/moderators | 403 | 403 | staff-1798034770763.jsonl L1
S.ownerCreate | API | PASS | POST /auth/moderators | 403 | 403 | staff-1798034770763.jsonl L2
S.invalid | API | PASS | POST /auth/moderators | 400 | 400 | staff-1798034770763.jsonl L3
S.empty | API | PASS | POST /auth/moderators | 400 | 400 | staff-1798034770763.jsonl L4
S.create | API | PASS | POST /auth/moderators | 201 | 201 | staff-1798034770763.jsonl L5
S.duplicate | API | PASS | POST /auth/moderators | 409 | 409 | staff-1798034770763.jsonl L6
S.dupName | API | PASS | POST /auth/moderators | 409 | 409 | staff-1798034770763.jsonl L7
S.dupEmail | API | PASS | POST /auth/moderators | 409 | 409 | staff-1798034770763.jsonl L8
S.noPersonnel | API | PASS | GET /personnel | 403 | 403 | staff-1798034770763.jsonl L9
S.list | API | PASS | GET /personnel | 200 | 200 | staff-1798034770763.jsonl L10
S.unique | API | PASS | único moderador y cuenta identificada | true | true | staff-1798034770763.jsonl L11
S.noEdit | API | PASS | PUT /personnel/{id} | 403 | 403 | staff-1798034770763.jsonl L12
S.blank | API | PASS | PUT /personnel/{id} | 400 | 400 | staff-1798034770763.jsonl L13
S.rename | API | PASS | PUT /personnel/{id} | 200 | 200 | staff-1798034770763.jsonl L14
S.profile | API | PASS | GET /staff/me | 200 | 200 | staff-1798034770763.jsonl L15
S.privacy | API | PASS | perfil sin huella ni credencial | true | true | staff-1798034770763.jsonl L16
S.resend | API | PASS | POST /auth/email/verification | 202 | 202 | staff-1798034770763.jsonl L17
S.verify | API | PASS | POST /auth/email/verify | 200 | 200 | staff-1798034770763.jsonl L18
S.deactivate | API | PASS | PUT /personnel/{id} | 200 | 200 | staff-1798034770763.jsonl L19
S.old | API | PASS | GET /staff/me | 401 | 401 | staff-1798034770763.jsonl L20
S.inactive | API | PASS | POST /auth/login | 401,403 | 403 | staff-1798034770763.jsonl L21
S.reactivate | API | PASS | PUT /personnel/{id} | 200 | 200 | staff-1798034770763.jsonl L22
S.oldAgain | API | PASS | GET /staff/me | 401 | 401 | staff-1798034770763.jsonl L23
S.fresh | API | PASS | GET /staff/me | 200 | 200 | staff-1798034770763.jsonl L24
S.role | API | PASS | nombre actualizado y cargo acotado | true | true | staff-1798034770763.jsonl L25
S.final | API | PASS | PUT /personnel/{id} | 200 | 200 | staff-1798034770763.jsonl L26
D.A.dash | WEB | PASS | cola de sistema | true | true | form-1798034844561.jsonl L2
D.A.local | WEB | PASS | panel de locales | true | true | form-1798034844561.jsonl L3
D.A.owner | WEB | PASS | buscar owner | true | true | form-1798034844561.jsonl L4
D.A.city | WEB | PASS | buscar city | true | true | form-1798034844561.jsonl L5
D.A.empty | WEB | PASS | buscar empty | true | true | form-1798034844561.jsonl L6
D.A.name | WEB | PASS | buscar name | true | true | form-1798034844561.jsonl L7
P.A.combine | WEB | PASS | Suspensión y Solicitud 5 activa | true | true | panel-1798035260543.jsonl L5
D.A.emptyLabel | WEB | FAIL | UX-98 mensaje ajeno al filtro | true | false | form-1798034844561.jsonl L9
D.A.reset | WEB | PASS | limpiar filtro y búsqueda | true | true | form-1798034844561.jsonl L10
D.A.category | WEB | PASS | categoría y búsqueda por local | true | true | form-1798034844561.jsonl L11
D.A.history | WEB | PASS | ficha con reactivación y acción de suspensión | true | true | form-1798034844561.jsonl L12
P.A.cancel | WEB | PASS | diálogo con justificación y cancelación sin PUT | true | true | panel-1798035260543.jsonl L6
D.A.users | WEB | PASS | buscar usuario en Gestión | true | true | form-1798034844561.jsonl L14
D.A.filters | WEB | PASS | filtro de suspensión y limpieza | true | true | form-1798034844561.jsonl L15
D.A.pqrs | WEB | PASS | bandeja de PQRS | true | true | form-1798034844561.jsonl L16
D.A.profile | WEB | PASS | perfil y sesiones | true | true | form-1798034844561.jsonl L17
P.A.reload | WEB | PASS | recarga conserva sesión sistema | true | true | panel-1798035260543.jsonl L7
BI.30 | API | PASS | GET /business/{id}/analytics | 200 | 200 | reports-1798034895341.jsonl L1
BI.cross | API | PASS | GET /business/{id}/analytics | 403 | 403 | reports-1798034895341.jsonl L2
BI.crossPDF | API | PASS | GET /business/{id}/export | 403 | 403 | reports-1798034895341.jsonl L3
BI.reverse | API | PASS | GET /business/{id}/analytics | 400 | 400 | reports-1798034895341.jsonl L4
BI.alt | API | PASS | GET /business/{id}/analytics | 200 | 200 | reports-1798034895341.jsonl L5
BI.prev | API | PASS | GET /business/{id}/analytics | 200 | 200 | reports-1798034895341.jsonl L6
BI.empty | API | PASS | GET /business/{id}/analytics | 200 | 200 | reports-1798034895341.jsonl L7
BI.noRows | API | PASS | sin datos ni actividad | true | true | reports-1798034895341.jsonl L8
BI.distinct | API | PASS | propios independientes | true | true | reports-1798034895341.jsonl L9
BI.matchPrev | API | PASS | siete indicadores del periodo anterior | true | true | reports-1798034895341.jsonl L10
BI.sum | API | PASS | suma de serie diaria | true | true | reports-1798034895341.jsonl L11
BI.peers | API | PASS | sin identificadores de terceros | true | true | reports-1798034895341.jsonl L12
BI.threshold | API | PASS | supresión demográfica | true | true | reports-1798034895341.jsonl L13
BI.thin | API | PASS | sin segmentos insuficientes | true | true | reports-1798034895341.jsonl L14
BI.commercialpdf | API | PASS | commercial pdf | true | true | reports-1798034895341.jsonl L15
BI.emptypdf | API | PASS | empty pdf | true | true | reports-1798034895341.jsonl L16
BI.moderationpdf | API | PASS | moderation pdf | true | true | reports-1798034895341.jsonl L17
BI.filter | API | PASS | tipo publicación en PDF | true | true | reports-1798034895341.jsonl L18
BI.commercialxlsx | API | PASS | commercial xlsx | true | true | reports-1798034895341.jsonl L19
BI.emptyxlsx | API | PASS | empty xlsx | true | true | reports-1798034895341.jsonl L20
BI.moderationxlsx | API | PASS | moderation xlsx | true | true | reports-1798034895341.jsonl L21
BI.noStaff | API | PASS | GET /staff/export | 403 | 403 | reports-1798034895341.jsonl L22
BI.badFilter | API | PASS | GET /staff/export | 400 | 400 | reports-1798034895341.jsonl L23
BI.scheduleCross | API | PASS | PUT /business/{id}/schedule | 403 | 403 | reports-1798034895341.jsonl L24
BI.schedulesemanal | API | PASS | PUT /business/{id}/schedule | 200 | 200 | reports-1798034895341.jsonl L25
BI.persistsemanal | API | FAIL | fecha civil del contrato | semanal/2026-12-24 | semanal/2026-12-24T00:00:00.000+00:00 | read-1798035168445.jsonl L1
BI.schedulemensual | API | PASS | PUT /business/{id}/schedule | 200 | 200 | reports-1798034895341.jsonl L27
BI.persistmensual | API | FAIL | fecha civil del contrato | mensual/2026-12-24 | mensual/2026-12-24T00:00:00.000+00:00 | read-1798035168445.jsonl L3
BI.scheduleoff | API | PASS | PUT /business/{id}/schedule | 200 | 200 | reports-1798034895341.jsonl L29
BI.persistoff | API | PASS | siguiente día de Bogotá y frecuencia única | true | true | reports-1798034895341.jsonl L30
L.auth | WEB | PASS | login mediante formulario | true | true | route-1798035717302.jsonl L1
O.first | WEB | PASS | identificación de local propio | true | true | owner-1798035079289.jsonl L2
R.select | WEB | PASS | cambio de local en encabezado | true | true | check-1798035457242.jsonl L5
R.active | WEB | PASS | indicador activo en Mi Local | true | true | check-1798035457242.jsonl L6
O.menu | WEB | PASS | menú por local | true | true | owner-1798035079289.jsonl L5
O.dish | WEB | PASS | formulario plato sin guardar | true | true | owner-1798035079289.jsonl L6
O.reserv | WEB | PASS | reservas e ingreso | true | true | owner-1798035079289.jsonl L7
O.ops | WEB | PASS | horarios y promociones | true | true | owner-1798035079289.jsonl L8
R.back | WEB | FAIL | navegación y regreso conserva selección | true | false | check-1798035457242.jsonl L7
O.bi | WEB | PASS | acceso analítica | true | true | owner-1798035079289.jsonl L10
O.period | WEB | PASS | selector de periodo rápido | true | true | owner-1798035079289.jsonl L11
O.PDF | WEB | PASS | descarga Web y firma PDF | true | true | owner-1798035079289.jsonl L12
O.XLSX | WEB | PASS | descarga Web y firma XLSX | true | true | owner-1798035079289.jsonl L13
O.offline | WEB | PASS | fallo de red solo en esta pestaña | true | true | owner-1798035079289.jsonl L14
O.online | WEB | PASS | recuperación comunicación REST | true | true | owner-1798035079289.jsonl L15
O.reload | WEB | PASS | recarga conserva sesión | true | true | owner-1798035079289.jsonl L16
R.store | WEB | FAIL | recarga conserva selección de establecimiento | true | false | check-1798035457242.jsonl L8
L.js | WEB | PASS | pageerror; destinos externos bloqueados 0 | 0 | 0 | route-1798035717302.jsonl L4
SQL.semanal | MySQL | PASS | programación sin duplicar | semanal/2026-12-24 | semanal/2026-12-24 | read-1798035168445.jsonl L2
SQL.mensual | MySQL | PASS | programación sin duplicar | mensual/2026-12-24 | mensual/2026-12-24 | read-1798035168445.jsonl L4
SQL.off | MySQL | PASS | sin programación residual | true | true | read-1798035168445.jsonl L5
H.public | WEB | PASS | catálogo visitante y búsqueda Solicitud 5 | true | true | check-1798035457242.jsonl L1
H.js | WEB | PASS | pageerror; destinos externos bloqueados 0 | 0 | 0 | check-1798035457242.jsonl L3
T.new | API | PASS | POST /restaurants | 201 | 201 | qa-1798035430855.jsonl L1
T.open | API | PASS | PUT /restaurants/{id}/status | 200 | 200 | qa-1798035430855.jsonl L2
T.capacity | API | PASS | PUT /business/{id}/capacity | 200 | 200 | qa-1798035430855.jsonl L3
T.badCap | API | PASS | PUT /business/{id}/capacity | 400 | 400 | qa-1798035430855.jsonl L4
T.hours | API | PASS | PUT /business/{id}/hours | 200 | 200 | qa-1798035430855.jsonl L5
T.noStaff | API | PASS | GET /team/{id}/capacity | 403 | 403 | qa-1798035430855.jsonl L6
T.noOther | API | PASS | POST /business/{id}/team | 403 | 403 | qa-1798035430855.jsonl L7
T.invite | API | PASS | POST /business/{id}/team | 200 | 200 | qa-1798035430855.jsonl L8
T.dup | API | PASS | POST /business/{id}/team | 409 | 409 | qa-1798035430855.jsonl L9
T.wrong | API | PASS | PUT /team/{id} | 409 | 409 | qa-1798035430855.jsonl L10
T.accept | API | PASS | PUT /team/{id} | 200 | 200 | qa-1798035430855.jsonl L11
T.noAdmission | API | PASS | POST /team/{id}/admission | 403 | 403 | qa-1798035430855.jsonl L12
T.up | API | PASS | PUT /business/{id}/team/{id} | 200 | 200 | qa-1798035430855.jsonl L13
T.same | API | PASS | PUT /business/{id}/team/{id} | 200 | 200 | qa-1798035430855.jsonl L14
T.closed | API | PASS | POST /reservations | 409 | 409 | qa-1798035430855.jsonl L15
T.race | API | PASS | dos solicitudes de tres plazas con aforo cinco | 201,409 | 201,409 | qa-1798035430855.jsonl L16
T.feedback | API | PASS | error de aforo con dos plazas libres | true | true | qa-1798035430855.jsonl L17
T.tooSmall | API | PASS | PUT /business/{id}/capacity | 409 | 409 | qa-1798035430855.jsonl L18
T.staff | API | PASS | GET /team/{id}/capacity | 200 | 200 | qa-1798035430855.jsonl L19
T.projected | API | PASS | agenda y proyección reales | true | true | qa-1798035430855.jsonl L20
T.foreign | API | PASS | GET /reservations | 403 | 403 | qa-1798035430855.jsonl L21
T.cantConfirm | API | PASS | PUT /reservations/{id} | 403 | 403 | qa-1798035430855.jsonl L22
T.confirm | API | PASS | PUT /reservations/{id} | 200 | 200 | qa-1798035430855.jsonl L23
T.cancel | API | PASS | PUT /reservations/{id} | 200 | 200 | qa-1798035430855.jsonl L24
T.released | API | PASS | liberación de cupos | true | true | qa-1798035430855.jsonl L25
T.remove | API | PASS | DELETE /business/{id}/team/{id} | 200 | 200 | qa-1798035430855.jsonl L26
T.disabled | API | PASS | GET /team/{id}/capacity | 403 | 403 | qa-1798035430855.jsonl L27
T.audit | API | PASS | alta, aceptación, edición y baja sin duplicar | true | true | qa-1798035430855.jsonl L28
T.inbox | API | PASS | avisos sin duplicados al invitado | true | true | qa-1798035430855.jsonl L29
T.sparse | API | PASS | GET /business/{id}/analytics | 200 | 200 | qa-1798035430855.jsonl L30
T.peers | API | PASS | categoría única sin comparativa | true | true | qa-1798035430855.jsonl L31
T.suspend | API | PASS | PUT /restaurants/{id}/status | 200 | 200 | qa-1798035430855.jsonl L32
T.block | API | PASS | POST /reservations | 409 | 409 | qa-1798035430855.jsonl L33
H.empty | WEB | PASS | sin resultados y nueva búsqueda | true | true | check-1798035457242.jsonl L2
F.venue | WEB | PASS | seleccionar sólo el local de ensayo suspendido | true | true | focus-1798035618988.jsonl L2
F.label | WEB | FAIL | UX-102 estado suspendido fiel al contrato | true | false | focus-1798035618988.jsonl L3
F.reason | WEB | FAIL | UX-102 motivo actual en cabecera | true | false | focus-1798035618988.jsonl L4
F.inbox | WEB | PASS | bandeja de propietario | true | true | focus-1798035618988.jsonl L5
F.category | WEB | FAIL | UX-105 las altas no deben aparecer en Promociones | true | false | focus-1798035618988.jsonl L6
F.mod | WEB | PASS | categoría de moderación | true | true | focus-1798035618988.jsonl L7
F.A.form | WEB | PASS | alta de moderador con validación vacía y sin POST | true | true | focus-1798035618988.jsonl L10
K.ticket | WEB | PASS | PQRS visible en lista con viewport ampliado | true | true | pqrsview-1798035930476.jsonl L3
F.A.small | WEB | PASS | vista de 390 sin scroll horizontal del documento | true | true | focus-1798035618988.jsonl L12
L.read | WEB | PASS | marca de lectura en el aviso exacto | true | true | route-1798035717302.jsonl L2
L.link | WEB | FAIL | UX-101 abrir sólo la aprobación del local de ensayo | true | false | route-1798035717302.jsonl L3
L.T.auth | WEB | PASS | login mediante formulario | true | true | route-1798035717302.jsonl L5
L.T.bell | WEB | PASS | campana para comensal de ensayo | true | true | route-1798035717302.jsonl L6
L.T.team | WEB | PASS | navegación desde aviso de equipo de prueba | true | true | route-1798035717302.jsonl L7
L.T.js | WEB | PASS | pageerror; destinos externos bloqueados 0 | 0 | 0 | route-1798035717302.jsonl L8
Z.authz | WEB | PASS | sesión de prueba cerrada mediante botón | true | true | scroll-1798035764774.jsonl L3
Y.auth | WEB | FAIL | login mediante formulario | true | false | ticket-1798035837169.jsonl L1
X.ownerstaff | API | PASS | GET /staff | 403 | 403 | controls-1798035856416.jsonl L1
X.ownerpersonnel | API | PASS | GET /personnel | 403 | 403 | controls-1798035856416.jsonl L2
X.ownergovernment | API | PASS | GET /staff/venues | 403 | 403 | controls-1798035856416.jsonl L3
X.ownerusers | API | PASS | GET /users | 403 | 403 | controls-1798035856416.jsonl L4
X.foodiestaff | API | PASS | GET /staff | 403 | 403 | controls-1798035856416.jsonl L5
X.foodiepersonnel | API | PASS | GET /personnel | 403 | 403 | controls-1798035856416.jsonl L6
X.foodiegovernment | API | PASS | GET /staff/venues | 403 | 403 | controls-1798035856416.jsonl L7
X.foodieusers | API | PASS | GET /users | 403 | 403 | controls-1798035856416.jsonl L8
X.noSystem | API | PASS | gestión de clientes separada de cuentas internas | true | true | controls-1798035856416.jsonl L9
X.adminfile | API | PASS | hojas con actuaciones del ensayo, filtros, sin fórmulas ni correo sintético | true | true | controls-1798035856416.jsonl L10
X.adminpdf | API | PASS | PDF con referencia cruzada e intervenciones del ensayo | true | true | controls-1798035856416.jsonl L11
X.modfile | API | PASS | hojas con actuaciones del ensayo, filtros, sin fórmulas ni correo sintético | true | true | controls-1798035856416.jsonl L12
X.modpdf | API | PASS | PDF con referencia cruzada e intervenciones del ensayo | true | true | controls-1798035856416.jsonl L13
X.ticket | API | PASS | GET /pqrs | 200 | 200 | controls-1798035856416.jsonl L14
X.closed | API | PASS | datos de cierre y respuesta visibles por API administrativa | true | true | controls-1798035856416.jsonl L15
K.response | WEB | PASS | HTTP del navegador incluye PQRS de ensayo con cierre y respuesta | true | true | pqrsview-1798035930476.jsonl L2
K.answer | WEB | PASS | respuesta visible en bandeja Web | true | true | pqrsview-1798035930476.jsonl L4
DB.5 | MySQL | PASS | Solicitud 5, longitud descripción y decisiones | coincidir con comprobación funcional o baseline | activo / 116 / 4 | CONTRASTES_23.md
DB.4 | MySQL | PASS | Solicitud 4 y aprobación | coincidir con comprobación funcional o baseline | activo / 1 | CONTRASTES_23.md
DB.temporal | MySQL | PASS | Retiro lógico y cinco decisiones | coincidir con comprobación funcional o baseline | 1 / 5 | CONTRASTES_23.md
DB.dish | MySQL | PASS | Precio, disponible y movimientos | coincidir con comprobación funcional o baseline | 4500 / 1 / 3 | CONTRASTES_23.md
DB.moderacion | MySQL | PASS | Casos resueltos y decisiones | coincidir con comprobación funcional o baseline | 6 / 7 | CONTRASTES_23.md
DB.lift | MySQL | PASS | Cierre de sanción, responsable y justificación | coincidir con comprobación funcional o baseline | 1 / 1 | CONTRASTES_23.md
DB.users | MySQL | PASS | Foodies nuevos, activos y verificados | coincidir con comprobación funcional o baseline | 4 / 4 / 4 | CONTRASTES_23.md
DB.staff | MySQL | PASS | Moderador nuevo, inactivo y verificado | coincidir con comprobación funcional o baseline | 1 / 0 / 1 | CONTRASTES_23.md
DB.pqrs | MySQL | PASS | Orden real por id del historial | coincidir con comprobación funcional o baseline | recibida, en gestión, resuelta, cerrada | CONTRASTES_23.md
DB.notices | MySQL | PASS | PQRS emitidas, archivadas y leídas en la cuenta de ensayo | coincidir con comprobación funcional o baseline | 4 / 4 / 4 | CONTRASTES_23.md
DB.escalation | MySQL | PASS | Avisos de escalamiento y destinatarios distintos | coincidir con comprobación funcional o baseline | 2 / 2 | CONTRASTES_23.md
DB.cohort | MySQL | PASS | Otros propietarios y establecimientos comparables | coincidir con comprobación funcional o baseline | 3 / 4 | CONTRASTES_23.md
DB.appointments | MySQL | PASS | Creadas sin canceladas, citas por día y completadas | coincidir con comprobación funcional o baseline | 11 / 9 / 8 | CONTRASTES_23.md
DB.ages | MySQL | PASS | Dos tamaños de grupo en origen, suprimido el inferior a 5 en API | coincidir con comprobación funcional o baseline | 5 / 3 | CONTRASTES_23.md
DB.visits | MySQL | PASS | Suma diaria de visitas frente a BI a 30 días | coincidir con comprobación funcional o baseline | 258 | CONTRASTES_23.md
DB.booking | MySQL | PASS | Carrera en Turnos, reservas creadas, canceladas e ingresos | coincidir con comprobación funcional o baseline | 1 / 1 / 0 | CONTRASTES_23.md
DB.member | MySQL | PASS | Retiro de permiso y bitácora | coincidir con comprobación funcional o baseline | inactivo / 4 | CONTRASTES_23.md
DB.team | MySQL | PASS | Avisos de equipo al colaborador y al titular | coincidir con comprobación funcional o baseline | 3 / 1 | CONTRASTES_23.md
DB.schema | MySQL | PASS | Versión y migraciones aplicadas con éxito | coincidir con comprobación funcional o baseline | 11 / 11 | CONTRASTES_23.md
DOC.commercialPDF | Archivo | PASS | Objetos y referencias válidas | coherencia estructural o numérica | 15 objetos, 6 páginas | CONTRASTES_23.md
DOC.emptyPDF | Archivo | PASS | PDF de periodo vacío con referencias válidas | coherencia estructural o numérica | 7 objetos, 2 páginas | CONTRASTES_23.md
DOC.commercialXLSX | Archivo | PASS | XML legible por hoja, sin fórmulas | coherencia estructural o numérica | 7 hojas, 7 filtros | CONTRASTES_23.md
DOC.emptyXLSX | Archivo | PASS | XML sin demografía para periodo vacío | coherencia estructural o numérica | 6 hojas, 6 filtros | CONTRASTES_23.md
DOC.match | Archivo | PASS | Siete indicadores XLSX frente a API | coherencia estructural o numérica | 258 / 0 / 0 / 1 / 2 / 0 / 11 | CONTRASTES_23.md
SIM.semanal | Simulación | PASS | Corte con un PDF, un encolado y siguiente fecha | 07/01/2027 | 07/01/2027 | CONTRASTES_23.md
SIM.bisiesto | Simulación | PASS | Corte con un PDF, un encolado y siguiente fecha | 29/02/2028 | 29/02/2028 | CONTRASTES_23.md
SIM.repetido | Simulación | PASS | Corte con un PDF, un encolado y siguiente fecha | 31/01/2027 | 31/01/2027 | CONTRASTES_23.md
SIM.enero | Simulación | FAIL | Días repetidos entre dos cortes mensuales | 0 | 2 | AMPLIACION_23.md
SIM.marzo | Simulación | FAIL | Días repetidos entre dos cortes mensuales | 0 | 1 | AMPLIACION_23.md
SIM.control | Simulación | PASS | Días repetidos entre dos cortes mensuales | 0 | 0 | AMPLIACION_23.md
PEND.1 | Accesibilidad | PENDING | Lector de pantalla, contraste y recortes interiores del canvas a 390 y 840 px | Pendiente | — | Requiere aceptación visual
PEND.2 | Mapa | PENDING | Permisos de ubicación, geocodificación y teselas reales | Pendiente | — | Proveedores externos excluidos
PEND.3 | Gobierno | PENDING | Nueva aprobación manual y evaluación visual del mensaje de éxito en interfaz | Pendiente | — | La API se verificó, no se repite la operación de 17.7
PEND.4 | Perfil | PENDING | Cambio de contraseña y cierre de otras sesiones del propietario | Pendiente | — | Excluido para proteger el trabajo simultáneo
PEND.5 | Media | PENDING | Subida de portada, galería y fotos y eliminación remota | Pendiente | — | Sin proveedor real permitido
PEND.6 | Entrega | PENDING | Entrega final y reintento tras error del proveedor de correo | Pendiente | — | El ensayo llegó a cola simulada
PEND.7 | PQRS | PENDING | Buscar y filtrar por asunto o estado en el panel | Pendiente | — | No se identificaron esos controles en la versión
PEND.8 | Android | PENDING | Cámara, QR físico y continuidad de la sesión del propietario | Pendiente | — | Exclusivo del propietario
PEND.9 | Diseño | PENDING | Verificar visualmente PDF completo y editar gráficos nativos en Excel tras rediseño | Pendiente | — | REP-21 y REP-22 se reservan para otra autorización
PEND.10 | Recorrido | PENDING | Alta, edición de carta, horarios y decisiones de moderación exclusivamente por clics | Pendiente | — | Se ejercitaron contratos con formularios Web parciales
PEND.11 | Caducidad | PENDING | Ejecución automática real tras vencer 24 horas y cambios de mes en servicio permanente | Pendiente | — | No se manipularon fechas compartidas
PEND.12 | Secundario | PENDING | Registro, recuperación y perfil móvil completos, mensajería externa y navegación de todos los avisos | Pendiente | — | Cobertura anterior o dependencias ajenas al laboratorio

## Intentos anteriores o invalidados

ID | Canal | Estado | Comprobación | Esperado | Obtenido | Evidencia
---|---|---|---|---|---|---
UI.A.stop | WEB | BLOCKED | interacción interrumpida → D.A.auth | complete | TimeoutError | ui-1797954359017.jsonl L1
UI.A.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.A.js | 0 | 0 | ui-1797954359017.jsonl L2
UI.M.auth | WEB | PASS | login mediante formulario → D.M.auth | true | true | ui-1797954359017.jsonl L3
UI.M.role | WEB | PASS | moderador sin alta de funcionarios → D.M.role | true | true | ui-1797954359017.jsonl L4
UI.M.small | WEB | PASS | ancho 840 sin desplazamiento del documento → D.M.small | true | true | ui-1797954359017.jsonl L5
UI.M.profile | WEB | BLOCKED | acceso a perfil de moderador → D.M.profile | visible | TimeoutError | ui-1797954359017.jsonl L6
UI.M.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.M.js | 0 | 0 | ui-1797954359017.jsonl L7
B.A.stop | WEB | BLOCKED | interacción interrumpida → D.A.auth | complete | Error | dash-1798034716334.jsonl L1
B.A.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.A.js | 0 | 0 | dash-1798034716334.jsonl L2
B.M.auth | WEB | PASS | login mediante formulario → D.M.auth | true | true | dash-1798034716334.jsonl L3
B.M.role | WEB | FAIL | moderador sin alta de funcionarios → D.M.role | true | false | dash-1798034716334.jsonl L4
B.M.small | WEB | PASS | ancho 840 sin desplazamiento del documento → D.M.small | true | true | dash-1798034716334.jsonl L5
B.M.profile | WEB | PASS | acceso a perfil de moderador → D.M.profile | true | true | dash-1798034716334.jsonl L6
B.M.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.M.js | 0 | 0 | dash-1798034716334.jsonl L7
BI.persistsemanal | API | FAIL | siguiente día de Bogotá y frecuencia única → BI.persistsemanal | true | false | reports-1798034895341.jsonl L26
BI.persistmensual | API | FAIL | siguiente día de Bogotá y frecuencia única → BI.persistmensual | true | false | reports-1798034895341.jsonl L28
O.auth | WEB | PASS | login mediante formulario → O.auth | true | true | owner-1798035079289.jsonl L1
O.select | WEB | BLOCKED | elegir segundo establecimiento → O.select | visible | TimeoutError | owner-1798035079289.jsonl L3
O.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → O.js | 0 | 0 | owner-1798035079289.jsonl L18
D.A.auth | WEB | PASS | login mediante formulario → D.A.auth | true | true | form-1798034844561.jsonl L1
D.A.combine | WEB | FAIL | búsqueda + suspendido sin coincidencias → D.A.combine | true | false | form-1798034844561.jsonl L8
D.A.cancel | WEB | FAIL | cancelar decisión sin modificar el estado → D.A.cancel | true | false | form-1798034844561.jsonl L13
D.A.reload | WEB | BLOCKED | restaurar sesión al recargar pestaña → D.A.reload | visible | ReferenceError | form-1798034844561.jsonl L18
D.A.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.A.js | 0 | 0 | form-1798034844561.jsonl L19
G.public | WEB | BLOCKED | catálogo visitante y búsqueda de Solicitud 5 → H.public | visible | TimeoutError | panel-1798035260543.jsonl L9
G.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → H.js | 0 | 0 | panel-1798035260543.jsonl L10
P.auth | WEB | PASS | login mediante formulario → O.auth | true | true | panel-1798035260543.jsonl L1
P.select | WEB | BLOCKED | selección y cierre lista de locales → O.select | visible | Error | panel-1798035260543.jsonl L2
O.active | WEB | PASS | estado activo en Mi Local → O.active | true | true | owner-1798035079289.jsonl L4
O.back | WEB | FAIL | retención del segundo local al regresar a Mi Local → O.back | true | false | owner-1798035079289.jsonl L9
O.store | WEB | FAIL | retención de local seleccionado tras recargar → O.store | true | false | owner-1798035079289.jsonl L17
P.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → O.js | 0 | 0 | panel-1798035260543.jsonl L3
R.auth | WEB | PASS | login mediante formulario → O.auth | true | true | check-1798035457242.jsonl L4
R.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → O.js | 0 | 0 | check-1798035457242.jsonl L9
P.A.auth | WEB | PASS | login mediante formulario → D.A.auth | true | true | panel-1798035260543.jsonl L4
P.A.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.A.js | 0 | 0 | panel-1798035260543.jsonl L8
F.auth | WEB | PASS | login mediante formulario → O.auth | true | true | focus-1798035618988.jsonl L1
F.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → O.js | 0 | 0 | focus-1798035618988.jsonl L8
F.A.auth | WEB | PASS | login mediante formulario → D.A.auth | true | true | focus-1798035618988.jsonl L9
F.A.pqrs | WEB | FAIL | bandeja incluye el caso cerrado de ensayo → Z.ticket | true | false | focus-1798035618988.jsonl L11
F.A.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.A.js | 0 | 0 | focus-1798035618988.jsonl L13
Z.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.A.js | 0 | 0 | scroll-1798035764774.jsonl L4
D.M.auth | WEB | PASS | login mediante formulario → D.M.auth | true | true | form-1798034844561.jsonl L20
Z.ticket | WEB | FAIL | asunto en lista tras desplazarse → Z.ticket | true | false | scroll-1798035764774.jsonl L2
D.M.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.M.js | 0 | 0 | form-1798034844561.jsonl L24
J.auth | WEB | PASS | login mediante formulario → D.M.auth | true | true | support-1798035878406.jsonl L1
J.response | WEB | PASS | HTTP del navegador incluye PQRS de ensayo con cierre y respuesta → J.response | true | true | support-1798035878406.jsonl L2
J.ticket | WEB | FAIL | PQRS visible en lista con viewport ampliado → Z.ticket | true | false | support-1798035878406.jsonl L3
J.answer | WEB | FAIL | respuesta visible en bandeja Web → J.answer | true | false | support-1798035878406.jsonl L4
J.js | WEB | PASS | pageerror; destinos externos bloqueados 0 → D.M.js | 0 | 0 | support-1798035878406.jsonl L5
