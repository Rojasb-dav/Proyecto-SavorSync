# SavorSync · DEMO-06.3 · Aceptación web desde 17.7

23 de diciembre de 2026 · Bogotá · Laboratorio sintético local

**Dictamen. GO condicionado para priorizar correcciones. Aceptación web integral pendiente. NO-GO para publicación. P0 abierto.** El negocio confirmó controles de titularidad y concurrencia en las rutas ejercitadas. Persisten inconsistencias de estado y navegación, selección del restaurante y periodos mensuales. Se probaron la interfaz y los contratos sin modificar el producto.

## Evidencia y alcance

- [Matriz con resultados, valores y referencias por fila](MATRIZ_WEB_177.md). Incluye reintentos desplazados y doce grupos pendientes.
- [Incidencias con pasos, causa, archivo, prioridad y propuesta](HALLAZGOS_177.md).
- [Consultas SQL, documentos, hashes y programador](CONTRASTES_23.md).
- [Ensayos de continuidad mensual y navegador](AMPLIACION_23.md).
- En esta carpeta se conservan JSONL por guion y ejecución. Para auditar una fila, ubicar el archivo y la línea de la última columna. El nombre anterior al guion identifica el script .cjs. No ejecutar en bloque estos scripts. Los que crean cuentas, locales, informes o actuaciones son operaciones con efectos persistentes. Los resultados se conservan para revisión sin reejecutarlos.

## A · Punto de partida y recuperación

Rama checkpoint/demo-06.1, HEAD 51596552d7bc23c24986492ed21fa4c6060de217. Al retomar, los dos contenedores históricos del laboratorio interactivo figuraban detenidos con salida 137 y no estaban disponibles los dos servicios de loopback. No se determinó el motivo. Se arrancaron los contenedores existentes, primero MySQL y luego la API, y los dos servidores locales previos de relay11.cjs. No se reconstruyó, restauró, migró ni pobló nuevamente el laboratorio. Se comprobó que el runtime y la base concordaban en V11. Se conservaron los originales y su aislamiento.

El archivo venue del 22/12 ya acreditaba la reactivación de la Solicitud 5. La nueva consulta confirmó su estado activo antes de nuevas operaciones. Se conservaron sus 12 resultados satisfactorios y dos fallos, sin repetir la escritura. En la serie ui había cinco resultados favorables y dos interrupciones de automatización. work.cjs estaba preparado y faltaban proceso activo, salida de pruebas y local temporal en la base. Se ejecutó una sola vez con datos nuevos. Sus 41 comprobaciones fueron favorables. Las pruebas sobre reservas usaron el 07/01/2027 y la analítica utilizó el 23/12/2026 como fecha de corte.

## B · Inventario de pantallas y acciones

Se revisó la superficie de mobile/lib/screens, con 38 archivos Dart, incluidos componentes y adaptadores que no son pantallas. La tabla distingue acceso observado y acciones verificadas por otros medios. Los nombres corresponden a archivos sin la extensión .dart. La presencia de una vista o una acción no equivale a una prueba aprobada.

Vistas y componentes | Acciones disponibles | Cobertura
---|---|---
splash/splash_screen, shell/role_based_shell, auth/login_screen | Inicio, restauración, navegación por rol, acceso visitante, menú de sesión, cierre | Chrome en perfiles separados, cierre Z.authz y recarga P.A.reload, O.reload. Un intento Y.auth sin diagnóstico suficiente.
auth/register_screen, email_verification_screen, forgot_password_screen | Alta, términos, OTP, reenvío y recuperación | Registro y OTP por API en cuentas temporales, reenvío de moderador. Recuperación anterior del propietario.
home/home_screen, search/search_screen, map/restaurant_map_screen, restaurants/restaurant_detail_screen | Feed, catálogo, búsqueda, filtros, detalle, menú, promociones, favoritos y mapas | H.public y H.empty en Chrome. Lecturas públicas y visibilidad por API. No se solicitó geolocalización ni cartografía externa.
restaurants/create_reservation_modal, reservation_ticket_modal, profile/profile_screen | Reserva, historial, cancelación, QR y publicaciones propias | Ciclo API de reserva y aforo con T. El QR físico y los historiales manuales quedan reservados.
posts/create_post_screen, post_detail_screen, profile/edit_profile_screen, privacy_screen | Publicaciones, edición, comentarios, seguimiento, privacidad y perfil | Creación, reporte, visibilidad y moderación por API. El recorrido social completo no se repitió.
settings/settings_screen, academic_settings, pqrs/create_pqrs_screen | Preferencias, términos, consentimiento, soporte, radicación e historial | PQRS Q y N por API y MySQL. Consentimiento previamente acreditado. Ninguna modificación de preferencias personales.
notifications/notification_center_screen | Campana, filtros, navegación, preferencias, lectura y archivo individual y masivo | F y L en Chrome. N por API en usuarios desechables. SQL por recurso. Incidencias UX-95, UX-101 y UX-105.
admin/restaurant_admin_dashboard | Mi Local, alta y selección, descripción, ubicación, foto, guardar y acceso a BI | R y F en Chrome. Creación y edición por API. Sin cargas de archivos.
admin/menu_management_screen, restaurant_profile_screen, offer_dialog | Alta y edición de platos, disponibilidad, categorías, promociones y eventos, horarios, excepciones, galería, respuesta a reseñas, calendario e historial | O.menu, O.dish y O.ops en Chrome, V en API. La creación de eventos, galería y respuestas no se validó de extremo a extremo.
admin/restaurant_reservations_screen, venue_panel, scan_stub, scan_web | Filtros y estados de reservas, validación de entrada, aforo, agenda, equipo, invitaciones, permisos e historial | Apertura Web, API y SQL con T. Cámara e ingreso físico excluidos. No se empleó código real de reserva.
admin/analytics_dashboard, report_download, report_download_web | Establecimiento, fechas rápidas y personalizadas, indicadores, comparativas, citas, consentimientos, exportación, programación y descarga | Web O.bi, O.period, O.PDF, O.XLSX y fallo de red aislado. Periodos y programación por API. Simulación de generación sin correo.
admin/moderation_screen, admin_components | Indicadores, cola, historial, justificación, aprobación, advertencia, ocultación, retirada, escalamiento, sanción, exportar, alta y gestión de moderadores | Roles en Chrome, formulario vacío y API C, S, X. Historial MySQL. Exportes de moderación verificados en memoria.
admin/user_governance_screen | Búsqueda, filtros, detalle, estado, activación y levantamiento de sanciones | D.A.users y D.A.filters, C y X. Se actuó solo sobre el autor nuevo.
admin/restaurant_approvals_screen | Búsqueda por nombre, ciudad y titular, estados, categoría, detalle, historial, acciones según rol, cancelar y retirar | D.A, P.A, V y 17.7. La retirada definitiva se limitó a Temporal.
admin/pqrs_management_screen | Bandeja, respuesta, gestión, resolución, cierre y tratamiento especial de solicitud administrativa | K.ticket y K.answer confirman asunto y respuesta en Chrome. Q acredita transiciones. No se identificaron búsqueda textual ni filtros de estado en la pantalla. La API admite selección por cliente con control de rol. Reapertura rechazada con 409.
admin/moderator_profile_screen | Perfil institucional, actividad, sesiones, edición y seguridad | Apertura por sistema y moderador. Consulta S.profile sin credenciales. No se cambiaron contraseñas de cuentas compartidas.

## C a F · Recuento consolidado y límites

Canal | Ejecutadas | Aprobadas | Fallidas
---|---:|---:|---:
API | 255 | 251 | 4
Chrome con Playwright | 64 | 56 | 8
Contrastes MySQL | 22 | 22 | 0
Inspección de archivos | 5 | 5 | 0
Java con dependencias simuladas | 6 | 4 | 2
**Total** | **352** | **338** | **14**

La unidad es una comprobación por canal, no un recorrido ni una obligación académica. En los 372 registros brutos JSONL hay 342 PASS, 23 FAIL y 7 BLOCKED. Tras separar 50 intentos por criterio quedan 322 registros. Se añadieron 30 contrastes documentados fuera del JSONL, incluidos 19 SQL, cinco de documentos y seis simulados. De los 352 resultados, 14 de la API proceden de 17.7 del día 22. Los intentos de interfaz del día anterior tienen comprobaciones posteriores. Los casos sustituidos no se suman. Ninguno de los siete bloqueos iniciales queda sin reintento. Otros doce grupos fuera del recuento ejecutado están pendientes o excluidos por alcance, identificados como PEND.1–12. No hay equivalencia entre catorce fallos de aserción y catorce defectos.

La selección por interfaz se realizó con perfiles privados de Chrome y destinos externos bloqueados. Se verificaron el formulario real, el árbol semántico de Flutter, llamadas y descargas. La extensión horizontal del documento fue aceptable a los anchos ensayados. No mide todos los recortes del canvas. Se simuló pérdida de red solo en el contexto de BI, con recuperación HTTP posterior. No se alteraron la red del sistema ni servicios compartidos.

Los timeouts iniciales se aislaron por etapa. Se sustituyeron las interacciones de prueba con campos por escritura de teclado, se esperó la respuesta de login y se acotó la localización al área visible del selector. Se corrigió la referencia a enable ausente en el auxiliar de recarga. El caso cerrado de PQRS estaba en la posición ocho de ocho devuelta al navegador. Desplazamiento y lectura de nodos y etiquetas accesibles permitieron verificar el asunto y la respuesta. Se conserva Y.auth como fallo de un intento sin estado HTTP recuperable. No se atribuye automáticamente al servidor.

## G a N · Resultados, causas y riesgos

- Establecimientos. La API mantuvo titularidad, validó campos, exigió motivo y rechazó la decisión simultánea duplicada con 200 y 409. La baja preservó cinco decisiones. El catálogo visitante mostró Solicitud 5. El formulario del titular confunde suspensión con trámite pendiente y omite el motivo. Cambiar de módulo o recargar pierde la selección del segundo local.
- Personas y gobierno. Se verificaron datos inválidos, tres formas de duplicado, activación OTP simulada, desactivación, alta y reactivación de un moderador nuevo. La sesión anterior siguió rechazada. Los endpoints administrativos devolvieron 403 al propietario y al Foodie. La prueba no intentó cambiar administradores preexistentes.
- Moderación. Seis publicaciones de prueba, seis casos resueltos, siete actuaciones, una elevación a administración y dos destinatarios distintos de escalamiento. Se comprobaron decisiones repetidas, justificación vacía y límite, visibilidad, sanción y levantamiento. La rehabilitación no recuperó el token anterior. Cuatro avisos PQRS se archivaron solo en la cuenta de ensayo. La asignación simultánea produjo 200 y 409. Los estados se reconstruyen por id del historial para desempatar el mismo segundo.
- Equipo y reservas. Dos solicitudes simultáneas de tres plazas sobre cinco produjeron 201 y 409 con dos cupos disponibles. La proyección fue 60 %. Tras confirmación y cancelación quedó libre la capacidad completa. La persona con permiso de agenda no pudo autorizar ingreso. La baja anuló el acceso. Se guardaron cuatro actuaciones y no se duplicó el cambio de permiso idéntico.
- BI. El corte 24/11 a 23/12 tuvo 258 visitas, 0 me gusta, 0 comentarios, 1 reseña, nota 2, 0 favoritos y 11 reservas creadas no canceladas. Hubo 9 citas por fecha de atención y 8 completadas. La comparación incluyó cuatro locales de tres titulares adicionales. Una categoría única no devolvió competidores. La API mostró dos segmentos de cinco personas y suprimió el grupo de tres. La segmentación se cotejó con consentimiento y reservas completadas, sin identificar a miembros.
- Informes. Descargas reales de Web, archivos API con datos y sin actividad, filtros de moderación y coherencia de totales de Excel con API. El PDF comercial tiene 6 páginas y 15 objetos con referencias comprobadas. El XLSX contiene 7 hojas filtradas, sin fórmulas, gráficos nativos ni configuración de impresión. En moderación ambos roles obtuvieron dos hojas, dos filtros y cero fórmulas. La identidad y el diseño visual final quedan para el propietario.
- Programación. La frecuencia semanal fue reemplazada por mensual sin duplicar y después se desactivó. MySQL marcó el 24/12, aunque el formato JSON no satisfizo dos aserciones. La prueba Java confirmó generación y solicitud única de entrega por periodo concreto. Comparar cortes consecutivos reveló días solapados en meses cortos. No se acreditó envío externo ni ejecución natural del siguiente día.
- Riesgos prioritarios. Un titular podría guardar cambios en otro local propio por pérdida de contexto. Un estado erróneo dificulta responder a una suspensión. El solapamiento distorsiona comparaciones aunque cada archivo sea único. La migración de clasificación de avisos debe distinguir promociones anteriores y evitar revelar notas internas.

El registro de hallazgos adjunto detalla los catorce resultados negativos. Nueve corresponden a UX confirmada en distintos canales o condiciones, dos son aserciones de formato, dos son cortes solapados y uno es el intento aislado de login.

## O · Intervención humana mínima posterior

1. Tras autorizar y realizar correcciones, comprobar visualmente selección de dos locales, motivo de suspensión, devolución y destino de avisos. Evitar volver a retirar locales en uso.
2. Comprobar a ancho estrecho y de escritorio los mensajes de éxito, los estados vacíos, contraste, foco y recortes. Revisar una exportación con actividad y una vacía.
3. Continuar en Android con el plan propio del propietario y su reserva protegida, sin repetir las operaciones administrativas ya aceptadas. La cita del 22/12 ya pasó respecto al corte del 23/12. No se reprogramó ni validó.

## P a S · Estado final y conservación

- Solicitud 4 activa, Solicitud 5 activa con descripción de 116 caracteres e historial de rechazo, aprobación, suspensión y reactivación. El indicador de aprobación no se modificó otra vez.
- W630a1ec8b Temporal retirado lógicamente. W630e38d85 Turnos suspendido deliberadamente para reproducir UX-102, con cinco cupos, una reserva cancelada sin ingreso y una membresía inactiva. No se borraron filas para devolver los datos a valores iniciales.
- Cuatro Foodies temporales activos y verificados y un moderador temporal verificado e inactivo. Se conservan los casos, decisiones y avisos de ensayo. Sin programación remanente de Solicitud 4. Ninguna cuenta, restaurante o reserva reservada para Android se utilizó como destino de mutaciones. Las pruebas generan avisos automáticos de negocio en los roles correspondientes.
- MySQL savorsync-demo03-qa-82a0c1b7 operativo con red none. API savorsync-demo063-api comparte la red aislada. foodies_demo063_upgrade, 11 de 11 migraciones, V11 con checksum -1944668183. Health UP en http://127.0.0.1:8080/actuator/health y Web 200 en http://127.0.0.1:8081/. SHA-256 de main.dart.js A40AD88A11853403208BC163F38EFC40FD01150B8BD8B14092315E31A4FBEF3C.
- Git al inicio y al cierre en checkpoint/demo-06.1, mismo HEAD, 65 archivos rastreados modificados, 25 entradas no rastreadas y cero indexadas. git diff --check terminó con 0. Los auxiliares de aceptación permanecen bajo build/ ignorado. No hubo commit, push, merge, aplicación de migraciones, despliegue, correcciones funcionales o alteración de ADB.
- Android. Permanece disponible el punto local de conexión. No se inspeccionó el teléfono, no se verificó el estado de su sesión ni se afirma que un recorrido físico haya pasado.

## T · Recomendación

Autorizar en primer lugar la corrección de UX-102 y UX-106, después la cadena de avisos UX-95, UX-96, UX-101 y UX-105 y la continuidad de periodos REP-24. Registrar el diagnóstico del login con información mínima y precisar el contrato civil. Repetir después únicamente los escenarios afectados. Mantener el rediseño REP-21 a REP-23 como trabajo diferenciado. Este informe no autoriza implementación ni publicación.
