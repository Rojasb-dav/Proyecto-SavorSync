# SavorSync · Matriz pública de DEMO-06.1

21 de diciembre de 2026 · Código de referencia `e52874e` · Laboratorio sintético

La matriz conserva los estados declarados en el expediente académico. Cada fila indica qué evidencia existe o qué falta. Una verificación se limita al alcance descrito. Los totales no representan porcentajes de avance.

| Grupo | Verificado | Implementado por validar | Parcial | Faltante | Bloqueado | Por decidir | Total |
|---|---:|---:|---:|---:|---:|---:|---:|
| Funcional | 5 | 36 | 48 | 2 | 4 | 4 | 99 |
| Casos de uso | 0 | 0 | 13 | 0 | 0 | 1 | 14 |
| No funcional | 1 | 3 | 14 | 1 | 0 | 1 | 20 |

## Aceptación pendiente

1. **Reservas.** Confirmar en Web, abrir el QR en Android, cancelar desde el perfil y comprobar el aviso, el estado y la liberación de la franja.
2. **Promociones.** Crear, desactivar, reactivar y retirar. Verificar la cuenta regresiva en Web y la visibilidad en Android.
3. **Soporte.** Copiar un radicado y verificar que el cierre administrativo llega al historial del titular con respuesta y fecha.

El [informe de ejecución](../README.md) documenta V9 en el laboratorio. P0 sigue abierto. La publicación en producción queda pendiente.

## Obligaciones funcionales

### RF01 · Cuentas y perfiles

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF01.01 | Por validar | Alta y unicidad en AuthService y registro central. Falta un alta desde el cliente actual con duplicado concurrente y comprobación de ambas tablas. |
| RF01.02 | Por decidir | Se conserva el rol solicitado y se exige aprobación. Ratificar la secuencia ante la redacción del manual y separar aprobación del local. |
| RF01.03 | Parcial | Desafíos OTP y reenvío probados con proveedor simulado. La entrega y la verificación de buzón siguen pendientes. |
| RF01.04 | Por validar | Cinco inicios válidos en HTTP y tres roles en Chrome. Verificar la plataforma y el vencimiento en ambos clientes. |
| RF01.05 | Parcial | Edición de perfil aceptada en Android. Pendiente foto propia servida tras recargar y privacidad de datos en terceros. |
| RF01.06 | Parcial | Restablecimiento con proveedor simulado y revocación en SessionMySqlTest. Falta recepción y recorrido de interfaz completo. |
| RF01.07 | Parcial | Desactivación y rechazo de la sesión en HTTP. Falta validar rehabilitación completa y el estado que ve el usuario. |
| RF01.08 | Verificado | Cinco cierres seguidos de 401 con la credencial anterior en smoke. El propietario acreditó cierre y retorno en Android. |
| RF01.09 | Parcial | Navegación por rol y 403 observados. La plataforma declarada no confiere permisos. Pendiente cotejar restricciones académicas por cliente. |

### RF02 · Publicaciones

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF02.01 | Por validar | Alta móvil acreditada y límite de 500 en el código. Falta acreditar 500 y 501 tanto en la app como en la API. |
| RF02.02 | Parcial | Imágenes ordenadas y titularidad con fixtures. Pendientes optimización y carga de cinco archivos con rechazo del sexto en aplicación. |
| RF02.03 | Por validar | Puntuaciones 4 y 3 persistidas en la prueba de comunidad. Cubrir extremos y valores inválidos desde el cliente. |
| RF02.04 | Por validar | Vista previa en create_post_screen.dart. Comparar conjunto de fotos, texto y estrellas antes y después de guardar. |
| RF02.05 | Por validar | Edición en Android y prueba HTTP de medios, dueño y rechazo fuera de plazo. Falta el límite exacto de 24 h en cliente. |
| RF02.06 | Por validar | Historial V7 restringido al autor y foto anterior probados en HTTP. Verificar versión, fecha y orden en pantalla. |
| RF02.07 | Parcial | Retirada inmediata y purga local probadas. Confirmar diálogo en móvil y política de evidencias y medios compartidos. |
| RF02.08 | Por validar | Ocultar y republicar cambia el recuento en la prueba de comunidad. Falta recorrido visual de autor y tercero. |
| RF02.09 | Verificado | Custodia local restringida. privateFollowAndSevenDayRetention conserva revisiones al día 6 y purga texto y referencias al 8. No acredita borrado remoto ni define custodio. |
| RF02.10 | Parcial | Borrador y publicación operativos en API. Falta acreditar ciclo de revisión y descarte extremo a extremo. |

### RF03 · Búsqueda y feed

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF03.01 | Por validar | search_screen.dart permite criterios combinados. Pendiente comparar homónimos y ubicaciones con el catálogo. |
| RF03.02 | Por validar | Hay filtros de precio, distancia y nota. Validar límites, reinicio y permiso denegado. |
| RF03.03 | Parcial | Orden y geolocalización implementados parcialmente. Pendiente contraste de relevancia y distancia con coordenadas controladas. |
| RF03.04 | Por validar | Prueba HTTP de página de hasta 20. Falta navegación de más de 40 filas sin duplicados ni huecos. |
| RF03.05 | Parcial | Ficha visitada en Android, menú poblado en API. Pendientes galería y horario especial con precios y reseñas en móvil. |
| RF03.06 | Parcial | Favoritos persistentes aceptados. Teselas externas bloqueadas en laboratorio. Validar marcadores y equivalencia de proveedor. |
| RF03.07 | Parcial | Prioridad por seguimiento y cercanía. Sin evidencia de combinación completa de preferencias ni comparación entre perfiles. |
| RF03.08 | Parcial | Caché pública probada en Flutter. Falta modo avión y reconexión. Revisar revocación durante la hora de vigencia y separación de sesiones. |
| RF03.09 | Por validar | Historial local autenticado. Confirmar aislamiento entre cuentas y que el visitante ni graba ni consulta búsquedas privadas. |
| RF03.10 | Parcial | Consulta visitante confirmada por el propietario. Revisar invitación al login frente a acciones ocultas y escrituras anónimas. |

### RF04 · Interacción social

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF04.01 | Parcial | Like móvil acreditado y unicidad y contadores concurrentes en MySQL. Falta propagación entre clientes y animación. |
| RF04.02 | Por validar | Comentarios móviles y rechazo de tercer nivel en HTTP. Verificar 200 y 201 caracteres e hilo de dos niveles en Android. |
| RF04.03 | Por validar | Reporte 201, borrado ajeno 404 y propio 204 en prueba de comunidad. Falta reflejo en ambos clientes. |
| RF04.04 | Por validar | Seguimiento concurrente idempotente y baja en pruebas Java. Cotejar contadores visuales tras recarga. |
| RF04.05 | Por validar | Sugerencias disponibles. Falta conjunto de exclusión propio, inactivo y ya seguido. |
| RF04.06 | Parcial | Solicitud concurrente única en HTTP, bandeja del titular y señales de dos clientes. Conservar seguidores al privatizar. Al publicar, cancelar entrantes sin convertirlos en seguidores. Falta caracterizar copias desconectadas. |
| RF04.07 | Parcial | Avisos en aplicación. Envíos externos pendientes de consentimiento, proveedor y comprobación. |

### RF05 · Restaurantes

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF05.01 | Parcial | Alta vinculada al dueño y aprobación separada. Falta expediente legal sintético, rechazo motivado y reenvío. |
| RF05.02 | Por validar | Perfil y horarios en panel con control de dueño. Completar edición de datos de contacto y rechazo cruzado por campo. |
| RF05.03 | Parcial | Galería admite medio propio y rechaza ajeno en HTTP. Validar orden, retirada y asociación externa. |
| RF05.04 | Por validar | CRUD y rechazo a otro dueño en managerWorkflowsAndExports. Chrome cambió disponibilidad y volvió a leerla. Falta comprobar la carta en Android. |
| RF05.05 | Parcial | Se registran tres revisiones en el ensayo de carta. Falta validar foto retenida, titularidad y acceso visual al historial. |
| RF05.06 | Por validar | Horario habitual y excepción persistidos, reserva de día cerrado rechazada con 409. Cotejar horario en móvil. |
| RF05.07 | Por validar | Alta 201 y sincronización de promociones validadas previamente por el propietario. Formulario con fechas y descuento, ventana persistente de 24 h, retiro lógico, reactivación y propiedad probados en laboratorio. Falta aceptación visual del ciclo y evento. |
| RF05.08 | Parcial | Alta y confirmación aceptadas. Cancelación por titular, rechazo cruzado, concurrencia, notificación y calendario comprobados en MySQL. Falta aceptación física del ticket actualizado y denominador de aforo. |
| RF05.09 | Parcial | Respuesta pública del dueño comprobada en HTTP. Falta historial de versiones de la respuesta. |
| RF05.10 | Por validar | Prueba de comunidad verificó cantidad y promedio y ocultación. Contrastar dos calificaciones y cambios de privacidad desde ficha y catálogo. |
| RF05.11 | Parcial | Aprobación y visibilidad por estado. Pendiente propagación en otra sesión sin recarga. |

### RF06 · Moderación y personal

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF06.01 | Parcial | Administración interna abre el formulario y el moderador no puede administrar personal. Regresión de desactivación. Falta alta completa y validar alcance de otros administradores. |
| RF06.02 | Por validar | Acceso y logout de ambos roles acreditados, restricciones HTTP probadas. Completar cotejo de fila y bloqueo de toda acción social. |
| RF06.03 | Parcial | Indicadores reales. En Chrome los pendientes bajaron de dos a uno y las actuaciones subieron de cero a una tras recargar. Sin actualización en vivo. |
| RF06.04 | Por validar | Reportes de publicaciones visibles y reporte de comentario creado en pruebas. Falta visualización de cada tipo y transición de revisión. |
| RF06.05 | Por validar | Ocultamiento y rechazo de segunda decisión probados por HTTP. Falta validar aprobar y eliminar con efecto en clientes. |
| RF06.06 | Parcial | Regla básica de repetición sobre comentarios reportados. Faltan repetición límite, falsos positivos y otros supuestos. |
| RF06.07 | Parcial | Revocación por suspensión probada previamente. No se acreditaron vigencia temporal, baneo y rehabilitación completos. |
| RF06.08 | Parcial | Panel de aprobación disponible. Verificar denegación, motivos, suspensión y reactivación con las dos autoridades. |
| RF06.09 | Por validar | Advertencia con nota registrada en Chrome. Cotejar actor, fecha y recurso de cada tipo de acción y acceso a historial. |
| RF06.10 | Faltante | Los reportes descargables corresponden al restaurante. Falta exportar moderación con permisos y filtros propios. |
| RF06.11 | Por decidir | UC-10 pide personal del local. Ratificar actor y alcance antes de ampliar roles internos. |

### RF07 · Analítica

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF07.01 | Por validar | POST de visita y diferencia entre períodos probados en HTTP. Falta abrir ficha móvil y cotejar incremento por establecimiento. Una apertura puede repetirse. |
| RF07.02 | Por validar | Consultas SQL sobre reseñas visibles, no porcentajes fijos. Verificar cada agregado ante bajas, ocultación y cambios de privacidad. |
| RF07.03 | Verificado | En Chrome se pasó de 30 a 14 días. Nueva consulta, serie de 14 días, barras y comparación 155 frente a 156 visitas. No mide personas únicas. |
| RF07.04 | Bloqueado | Sin datos y consentimiento habilitados para edad, género y ubicación. Definir base autorizada, supresión de grupos pequeños y ausencia de datos. |
| RF07.05 | Faltante | La comparativa temporal del titular no satisface la comparación con otros locales de categoría equivalente. Diseñar agregación anónima. |
| RF07.06 | Verificado | Chrome descargó ambos formatos. Se leyeron sus estructuras, rango y 14 valores por archivo frente a la respuesta de BI. No se evaluó maquetación impresa. |
| RF07.07 | Parcial | Semanal y mensual generan PDF local. Hay evidencia de generación controlada. Faltan entrega única, fallos y destinatario en buzón autorizado. |
| RF07.08 | Parcial | Siete indicadores y comparación descriptiva. Documentar límites de eventos reversibles y evitar inferir personas únicas o causalidad. |

### RF08 · Notificaciones

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF08.01 | Parcial | Aviso de interacción, preferencias y vinculación de dispositivo implementados. Faltan permiso nativo y comprobación de push. |
| RF08.02 | Parcial | Aviso a seguidores al publicar y comprobación de elegibilidad. Falta acreditar apertura tras pérdida de permisos. |
| RF08.03 | Parcial | Reseña pública genera aviso al titular. Falta transportador real y recepción. |
| RF08.04 | Parcial | Seguridad simulada separada. PQRS, reservas y aprobación tienen eventos. Faltan confirmaciones externas y programación integral. |
| RF08.05 | Bloqueado | Recuperación simulada. Proveedor intencionalmente deshabilitado en este entorno. |
| RF08.06 | Parcial | REST por titular y lectura individual y masiva. Filtros, contador y archivo lógico en cliente. Pendiente aceptar cada rol. |
| RF08.07 | Parcial | Historial y filtro por tipo. En reconexión se recupera el estado REST, sin garantizar reconstrucción de cada transición. |
| RF08.08 | Parcial | Preferencias persistentes por canal y tipo, silencio temporal. Seguridad independiente. Validar preferencias con transporte real. |
| RF08.09 | Parcial | Bandeja y avisos de reserva, aprobación y reseña. Falta acreditar cada destino y entrega externa. |
| RF08.10 | Parcial | Buzón por empleado para reportes, altas y PQRS. Escalamientos y aceptación de todos los destinos pendientes. |

### RF09 · PQRS

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF09.01 | Parcial | Perfil → Configuración → Soporte / PQRS. Alta y radicado aceptados antes de reorganizar la entrada. Pendientes las cuatro variantes y repetición tras cierre. |
| RF09.02 | Parcial | Consulta propia aceptada. Línea de tiempo validada en widget claro y oscuro. Verificar copia manual y varias respuestas reales del laboratorio. |
| RF09.03 | Verificado | Autoasignación explícita en Chrome con PUT 200, empleado responsable y transición a gestión. No se acredita reasignación a terceros. |
| RF09.04 | Parcial | El propietario confirmó asignación, resolución, respuesta y actualización automática. Cierre y condiciones de reapertura pendientes. |
| RF09.05 | Por validar | Respuesta persistida y visible, gestión y cierre separados en controlador. Verificar fechas visibles en ambas plataformas. |
| RF09.06 | Parcial | Avisos a cliente y empleados e invalidación de la cola de trabajo. Sin entrega real acreditada. |
| RF09.07 | Parcial | Historial V7 y edición interna restringida. Confirmar consulta integral del asignado, caso cerrado y conflictos simultáneos. |

### RF10 · Integraciones

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF10.01 | Por decidir | Flutter Map, ubicación y distancia presentes. Ratificar equivalencia con Google Maps y validar con teselas autorizadas. |
| RF10.02 | Bloqueado | Integración firmada y propiedad probadas con dobles. Sin carga, optimización ni eliminación reales en este laboratorio. |
| RF10.03 | Parcial | Contrato de alta, renovación y baja por sesión de cliente en V8. SDK Firebase no instalado. Push Android y Web pendientes. |
| RF10.04 | Bloqueado | Adaptador Brevo con pruebas simuladas. Falta entrega real y correos de confirmación fuera de autenticación. |
| RF10.05 | Parcial | Visita y métricas agregadas implementadas. Definir consentimiento y verificar los eventos de seguimiento permitidos. |
| RF10.06 | Parcial | WebSocket autenticado con dos conexiones, rechazo de pase repetido y revocación. Relectura REST tras señal. Falta probar todos los recursos y condiciones de desconexión. |

### RF11 · Acceso y sesiones

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| RF11.01 | Por validar | BCrypt y límite de 72 bytes cubiertos en Java. Pendiente validación de mensajes en ambos formularios. |
| RF11.02 | Por validar | Login y JWT firmados probados en backend. Contrastar todos los claims y configuración efectiva sin registrar tokens. |
| RF11.03 | Por validar | Bearer y restauración probados por separado. Falta expiración durante uso y retorno visual en Android y Web. |
| RF11.04 | Por validar | Validación y revocación HTTP probadas. Queda documentar el tratamiento de cambios administrativos directos y cotejar la cobertura histórica. |
| RF11.05 | Parcial | 403 en accesos cruzados y control por dueño de restaurante. No usar X-Platform para elevar privilegios. |
| RF11.06 | Por decidir | Visitante consultó la ficha y comentarios. Ratificar excepción pública de UC-03 frente a RF11. |
| RF11.07 | Por validar | Persistencia por tipo de cuenta en Java. Verificar IP y plataforma declarada detrás del intermediario previsto. |
| RF11.08 | Por validar | Rechazo por estado y controles de identidad en backend. Confirmar indistinguibilidad de errores en interfaz. |
| RF11.09 | Por validar | Uso único, expiración y concurrencia cubiertos parcialmente en Java. Confirmar ventana de 15 minutos y recepción en buzón. |
| RF11.10 | Por validar | Revocación 401 en los cinco perfiles. Pendiente inspección del artefacto final distribuible para descartar secretos. |

## Casos de uso

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| UC-01 · Clientes | Parcial | Android acreditó login, perfil y cierre. Falta alta y recuperación con recepción de correo. |
| UC-02 · Publicaciones | Parcial | Creación y edición acreditadas. Falta ciclo multimedia completo con historial y borrado. |
| UC-03 · Búsqueda y favoritos | Parcial | Visitante y favoritos aceptados. Pendientes permisos, ubicación y sincronización de caché. |
| UC-04 · Interacción social | Parcial | La aprobación privada y los avisos tienen contratos por titular. Faltan todas las transiciones visuales en dos plataformas. |
| UC-05 · Notificaciones del Foodie | Parcial | Bandeja, filtro, preferencias y lectura. Faltan envío externo y apertura de todos los destinos. |
| UC-06 · PQRS del cliente | Parcial | Alta, radicado, historial y actualización hasta resolución acreditados. Cierre definitivo y acuse externo pendientes. |
| UC-07 · Gestión del restaurante | Parcial | Carta, promociones y reservas sincronizadas según aceptación previa. Confirmar baja desde Foodie y retiro administrativo en las interfaces. Pendientes expediente legal y capacidad. |
| UC-08 · Reportes y analítica | Parcial | Fechas y exportación acreditadas. Faltan demografía autorizada y envío periódico. |
| UC-09 · Avisos al restaurante | Parcial | Bandeja del titular conectada. Verificar cada tipo y enlace en el panel. |
| UC-10 · Empleados del local | Por decidir | El manual pide personal por establecimiento. El panel interno gestiona moderadores. Delimitar los permisos y la pertenencia a cada local. |
| UC-11 · Moderación | Parcial | Cola y advertencia auditada. Completar revisión explícita y ciclo de sanción. |
| UC-12 · PQRS del empleado | Parcial | Cola Web y avisos nuevos. Completar prueba de cada estado y destinatario. |
| UC-13 · Avisos internos | Parcial | Alertas de moderación por empleado y contador. Falta recorrido de escalamiento. |
| UC-14 · Acceso seguro | Parcial | Cuatro roles, rechazo 401 y 403 y revocación acreditados. Pendiente confirmar excepciones de visitante y recuperación real. |

## Obligaciones no funcionales

| ID | Estado | Evidencia y pendiente |
|---|---|---|
| N01 · Respuesta | Parcial | Carga e interacción observadas. Medir latencia de recorridos locales y feedback. |
| N02 · Concurrencia | Por validar | Agregaciones SQL y algunas pruebas concurrentes. Medir consultas y tiempo con dos sesiones. |
| N03 · Fluidez móvil | Parcial | APK compilado. Medir memoria y fluidez en dispositivo con la versión actual. |
| N04 · Escalabilidad | Por validar | API y persistencia separadas. Pendiente documentar estado compartido y tareas programadas ante réplicas sin exigir inversión. |
| N05 · Usabilidad | Parcial | Recorridos humanos anteriores y automatización Web. Validar comprensión de textos, estados y navegación. |
| N06 · Accesibilidad | Parcial | Chrome identifica botones, filtros y campos. Falta lector de pantalla, contraste y teclado. |
| N07 · Adaptabilidad | Parcial | Validado panel a 1500 × 1000. Faltan orientación y anchuras pequeñas. |
| N08 · Acceso | Parcial | Se probaron roles, cierre y revocación local. Falta verificar el correo real y la recuperación integral. |
| N09 · Protección de datos | Parcial | HTTP de laboratorio solo en loopback. Revisar almacenamiento local y transporte del entorno autorizado. |
| N10 · Validación | Parcial | Hay límites y titularidad. Faltan entradas inválidas en todos los formularios nuevos. |
| N11 · Disponibilidad | Parcial | Salud disponible puntualmente. Falta ensayo de sesión completa de sustentación. |
| N12 · Tolerancia a fallos | Parcial | Estado de sesión sin conexión observado en Android. Faltan recuperación integral, GPS y privacidad ante desconexión prolongada. |
| N13 · Integridad | Parcial | V9 se instaló en limpio y sobre una copia V8. Se conservaron ocho entradas de Flyway. Sigue pendiente la incompatibilidad histórica de V5 con utf8mb4_0900_ai_ci. |
| N14 · Modularidad | Por validar | Capas identificadas. Revisar lógica concentrada en controladores y reutilización. |
| N15 · Documentación | Parcial | Contratos de preferencias y dispositivos, aislamiento y procedimiento de recuperación documentados. Pendiente validación de proveedores. |
| N16 · Pruebas | Verificado | El informe de DEMO-06.1 registra 134 pruebas Java y 30 Flutter aprobadas sin omisiones. El total no demuestra por sí solo que se repitieran todos los escenarios históricos. |
| N17 · Plataformas | Por decidir | Android y Web compilados. Definir expectativa de iOS y probarla si aplica. |
| N18 · Portabilidad | Parcial | Adaptadores de correo y archivos. Pendientes servicios de mapa y mensajería y comportamiento desconectado. |
| N19 · Privacidad | Parcial | Privacidad y purga local parciales. Definir consentimiento, custodia, derechos y retención de terceros. |
| N20 · Términos | Faltante | Pendiente mostrar términos claros y documentar su aceptación en el cliente. |
