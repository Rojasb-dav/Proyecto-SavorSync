# Configuración de infraestructura

## Laboratorio DEMO-06.3

Flyway V11 añade bloqueo temporal atribuible, responsable y justificación de cierre, bitácora de locales, cargo y permiso en el historial de equipos, y tipos de aviso. No reconstruye motivos anteriores. V1–V10 continúan inmutables. V11 solo está habilitada para ensayo sobre copias sintéticas locales. En MySQL usar utf8mb4_unicode_ci para el recorrido completo por la incompatibilidad histórica de V5 con utf8mb4_0900_ai_ci.

Verificar copia recuperable, recuentos y esquema de destino antes de migrar. En caso de fallo de DDL conservar la copia fallida para diagnóstico y recuperar en otro esquema con el backend V10 correspondiente. No apuntar el ejecutable V11 a V10 ni dar por transaccional el conjunto de DDL.

El planificador utiliza America/Bogota. Al configurar o cambiar la frecuencia se establece el día siguiente como primer corte, sin prometer una hora exacta de entrega. La tarea horaria genera hasta el día anterior al corte. Repetir frecuencia conserva la fecha. Los cortes siguientes se calculan con una semana o un mes natural desde el anterior, ajustando al último día disponible si es preciso. La entrega por correo se verifica por separado.

La guía y los límites de aceptación están en [DEMO-06.3](DEMO-06.3.md). No se requieren nuevas bibliotecas de informes, claves reales ni servicios externos para el ensayo.


## DEMO-06.2 · entorno de aceptación separado

El laboratorio local exige MySQL aislado, perfil test, Hibernate validate y la cadena V1–V10 sin seed de producción. V10 conserva las filas y los checksums previos. Aforo, ingreso, términos anteriores y datos demográficos quedan sin valor cuando no existe evidencia. Se asigna una referencia aleatoria a reservas pendientes y confirmadas previas. El DDL añade cinco tablas, doce relaciones y la acción de escalamiento. No asume reversión transaccional.

1. Antes de actualizar, identificar esquema sintético, versión, intercalación y conteos. Detener escrituras en la copia. Exportar esquema, historial, datos y triggers. Probar restauración en un esquema distinto y comparar checksums y conteos. No reutilizar laboratorios históricos.
2. Instalar desde vacío o actualizar la copia verificada usando el usuario de migración y `utf8mb4_unicode_ci`. La combinación histórica con `utf8mb4_0900_ai_ci` puede fallar en V5. No editar V5. Ejecutar validate, migrate y una segunda comprobación sin pendientes. Revisar claves, índices, triggers, registros y arranque Hibernate con el usuario DML.
3. Si hay DDL parcial, aislar el esquema fallido y conservar su historial para diagnóstico. Recuperar la copia previa en otro esquema vacío. Arrancar V9 únicamente con esquema V9. No modificar checksums ni ejecutar repair. Evitar perder escrituras posteriores al corte.
4. Para una demostración limpia futura usar otra base vacía y la misma cadena aprobada. Mantener seeder deshabilitado. Aprovisionar el primer administrador por consola privada mediante `--savorsync-bootstrap-admin` con el indicador temporal del runbook. Desactivar el indicador. Registrar las cuentas de demostración por los flujos oficiales, verificar correo y aprobar roles y locales por separado. No importar fixtures. Respaldar y probar recuperación antes de aceptar el corte. Este procedimiento no autoriza una operación remota.

### Configuración pendiente del propietario

| Orden | Servicio | Entrada privada y acción previa | Comprobación posterior |
|---|---|---|---|
| 1 | MySQL y servidor | Confirmar copia recuperable, CA, privilegios separados y aprobación del esquema. Mantener TLS, guard y Flyway separado de producción. | Validar historial, perfil, acceso por rol, memoria y arranque en frío. |
| 2 | Brevo | Cuenta con remitente verificado y permiso de envío transaccional. Inyectar BREVO_API_KEY, BREVO_SENDER_EMAIL y BREVO_SENDER_NAME. El correo de avisos está activo por defecto desde V12. APP_NOTICES_EMAIL=false lo apaga en todo el servidor y cada cuenta elige sus tipos en Preferencias. | Probar OTP, reenvío y un aviso en buzón propio, límites de cuota y no duplicación. El envío de avisos se separa del correo de seguridad. |
| 3 | Cloudinary | Confirmar revocación de la clave expuesta. Inyectar CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY y CLOUDINARY_API_SECRET restringidos al servidor. | Usar un medio de prueba, comprobar propiedad, acceso y eliminación tras retención. Revisar cuota de transformación y almacenamiento. |
| 4 | Firebase | Proyecto autorizado para mensajería únicamente. Configuración de aplicación Android co.edu.umb.savorsync, identidad de envío limitada del servidor, APP_PUSH_KEY y, si se aprueba push Web, configuración Web y VAPID. | Vincular con sesión real de prueba, revisar permisos, renovación, notificación, apertura y desvinculación. Falta SDK y entrega FCM. Mantener bandeja y WebSocket. |
| 5 | Android y Web | Firma privada mediante SAVORSYNC_KEYSTORE, SAVORSYNC_STORE_PASSWORD, SAVORSYNC_KEY_ALIAS y SAVORSYNC_KEY_PASSWORD. No incluir en Git. Para distribución usar URL HTTPS y CORS exacto. | Comprobar compilación firmada solo después de autorización, CSP y dominios. Verificar permisos GPS y uso permitido de teselas antes de habilitar mapa en línea. |

No activar facturación ni ampliar planes sin una decisión del propietario. Las pruebas locales usan datos sintéticos. En el dispositivo sin red no es posible retirar copias ya descargadas hasta recuperar conectividad. La caché de primera página pública sin posición tiene vigencia de una hora. El acceso Web utiliza sessionStorage, legible por scripts del origen. No ofrece aislamiento HttpOnly. Android requiere prueba de migración de la sesión y de pérdida de acceso a la clave del sistema.


## DEMO-06.1 · copia local V9

El laboratorio usa `savorsync-demo03-qa-82a0c1b7` con red Docker `none`. El backend `savorsync-demo061-api` comparte únicamente esa red de loopback, perfil test, clave JWT efímera, correo deshabilitado y sin acceso a proveedores. El arranque valida con Hibernate y Flyway las bases sintéticas `foodies_demo061_clean_u` y `foodies_demo061_upgrade`. La API usa la segunda. El puente de prueba `backend/backend/build/accept-v7/relay9.cjs` admite `8080` para API y `web` para el cliente en 8081. Es material auxiliar de laboratorio. No distribuir el directorio build ni los recursos de automatización. Al reiniciar deberá iniciarse sesión nuevamente.

Se verificó la restauración en copia del respaldo interno `/var/lib/mysql-files/demo061-before9.sql` con SHA-256 `aabb32289646c852b7c9f400ad04264ce800b60d023d45134b38bd328ddf34c2`. No extraer el respaldo ni versionarlo. V9 añade a promociones dos fechas UTC anulables de precisión microsegundo e índice por actividad, retiro y baja. No usa updated_at como sustituto de desactivada_at. No toca eventos ni retira inactivas antiguas automáticamente. Una tarea condicional cada minuto registra el retiro a partir de las 24 h. La consulta excluye vencidas aunque la tarea esté retrasada. No existe FK de otras tablas hacia la promoción ni medio asociado en este modelo. Se conserva la fila para trazabilidad.

El historial V8 original queda separado de esta copia. No arrancar el contenedor anterior con las clases actuales, pues el directorio de ejecución compilado es compartido y el lanzador migra al iniciar. Para regresar a V8, detener exclusivamente el puente y la API de esta iteración, restaurar un entorno de ejecución de V8 con sus clases y solo V1–V8, comprobar hashes y apuntar a una copia separada validada. Si falla el DDL, aislar esa copia y restituir otra nueva desde el respaldo confirmado. No ejecutar repair, clean ni retroceder el historial. La autorización de V9 solo cubre laboratorios sintéticos. Nunca aplicar este paquete a un destino externo.

## DEMO-06 local · sin autorización de proveedores

La API de aceptación es exclusiva de loopback, con perfil test. Se reserva foodies_demo05_local para V7 y se usa foodies_demo06_upgrade para la copia V8. El servidor comparte únicamente el espacio de red aislado del laboratorio. El puente local permite WebSocket en 127.0.0.1:8080 desde el origen exacto de la Web (127.0.0.1:8081). No trasladar esta excepción HTTP a una red pública. Flutter utiliza API_BASE_URL, ALLOW_LOCAL_HTTP y LOCAL_DEMO. En la compilación de ensayo LOCAL_DEMO=true evita descargas de tipografía, teselas y geocodificación del editor de establecimiento. No se sustituye la posición de un restaurante por la del centro del mapa.

El propietario debe autorizar cada proveedor por separado. No entregar claves por chat. Usar una consola privada y variables efímeras. Ninguna credencial de proveedor o sesión debe acabar en un URL, un APK, una captura o un registro de solicitudes. Excluir de logs Authorization y Sec-WebSocket-Protocol.

- A. Remitente y buzón de ensayo controlados para Brevo. Probar un mensaje de verificación y otro de recuperación, distinguir aceptación y recepción, comprobar vencimiento y rechazo de reutilización. Los avisos de negocio no comparten el canal OTP.
- B. Antes de habilitar Cloudinary verificar revocación de la clave expuesta, clave no Root limitada a foodies, política de activos firmados y referencias de históricos. No usar material legal. Probar con JPEG y PNG sintéticos.
- C y D. Para Android se requieren Firebase Core y Messaging de FlutterFire y configuración Android compatible con co.edu.umb.savorsync. El manifiesto ya declara POST_NOTIFICATIONS. Falta la validación de versiones autorizadas, dependencias, permiso en ejecución, token, renovación, revocación y prueba en ambos estados de la app. Spring sigue siendo la autoridad de sesiones. Para el servidor evaluar HTTP v1 con identidad de servicio restringida y credenciales temporales. No incorporar Firebase Auth.
- E. UC-09 y UC-13 necesitan avisos de panel. Se propone bandeja persistente y WebSocket para sesión abierta. Si se exige entrega con la pestaña cerrada también se necesita FCM Web, permiso, VAPID, service worker y origen seguro. No retirar esa obligación por inferencia.
- F. Flutter Map y OpenStreetMap permiten marcadores y distancia sin Google Maps Platform. No se acredita cartografía offline ni se resuelve la equivalencia académica. Requiere validación de ubicación con consentimiento, sin registrar coordenadas privadas.

### V8 de DEMO-06 · autorización exclusiva para esquemas sintéticos

Usar utf8mb4_unicode_ci desde la creación de la base. El primer ensayo limpio con utf8mb4_0900_ai_ci falló antes de V8 con error 1267. No alterar V1–V7. Antes de migrar, respaldar solo el esquema de prueba, comprobar SHA-256 y restaurar con triggers e historial en una base distinta. Validar las siete filas anteriores y ejecutar Flyway en esa copia. Frente a DDL parcial, conservar el intento, restaurar otro esquema y volver a validar. Para volver al entorno anterior, usar su ejecutable V7 con su propia base intacta.

APP_PUSH_KEY requiere 32 bytes aleatorios en Base64 inyectados al proceso y fuera de Git. El backend cifra tokens con AES-GCM, nonce nuevo y contexto de cuenta e instalación. Se conserva una huella HMAC para unicidad. La baja elimina ambos valores. Reinscribir al cambiar de cuenta o de clave. No se ha activado FCM. El trabajador consume únicamente si hay un transporte registrado. No corresponde instalar adaptadores simultáneos para una misma entrega. Se reserva la entrega antes de invocar al proveedor. Un resultado ambiguo queda incierto sin reenvío automático. Máximo tres intentos con esperas de 30 y 120 segundos solo ante rechazo transitorio explícito. Se cancelan pendientes al día para evitar alertas obsoletas. Depurar resultados tras 30 días para diagnóstico local, y vínculos dados de baja y avisos archivados sin entregas tras 31 días. Caducar dispositivos sin renovar a los 60 días o al vencer la sesión. Estos plazos son operativos de la demo y requieren revisión si cambia su finalidad.

Desde PUSH-01 el servidor envía por FCM HTTP v1 sin SDK. `FIREBASE_CREDENTIALS_FILE` es la ruta del archivo de cuenta de servicio, fuera de Git. Si falta esa ruta, el archivo no es válido o `APP_PUSH_KEY` no tiene 32 bytes en Base64, el servidor arranca igual y sin push. En Android, `google-services.json` se copia a `mobile/android/app/`, está ignorado por Git y, si falta, la app compila y funciona sin push. La app usa firebase_core 4.15.0 y firebase_messaging 16.7.0. La web no inicializa Firebase.

Candidatos Android sin instalar, consultados el 17 de diciembre de 2026 en [la matriz oficial de FlutterFire](https://firebase.google.com/support/release-notes/flutter): firebase_core 4.2.1 y firebase_messaging 16.0.4, Dart >=3.2 y <4, Flutter >=3.3. Validar resolución de transitivas, configuración nativa Android y build antes de habilitar. Solicitar permiso de notificaciones, atender alta y renovación, recepción en primer y segundo plano y apertura desde aplicación detenida. Mantener JWT como identidad. Web conserva bandeja y WebSocket mientras esté abierta. Push Web cerrado requeriría consentimiento, service worker y VAPID. No se ha aceptado como equivalente el acceso con Web abierta.

V7 ya permite resolver solicitudes privadas, historial PQRS y bandejas persistentes por destinatario. No permite recordar preferencias entre dispositivos, identificar una instalación, asociar un recurso estructurado a cada aviso ni recuperar entregas pendientes tras una caída. No reutilizar textos, preferencias de Flutter o identificadores de sesión para esos fines.

| Estructura aditiva propuesta | Integridad y uso |
|---|---|
| preferencias_aviso | PK UUID. FK opcionales cliente_id y empleado_id con CHECK de titular único. Canal y tipo obligatorios, habilitada y silencio_hasta. Dos índices únicos por titular, canal y tipo. Excluir autenticación, recuperación y alertas obligatorias del silenciamiento. |
| dispositivos_push | PK UUID, FK cliente_id, identificador aleatorio de instalación, plataforma, token cifrado, versión de clave y huella HMAC única, alta, renovación y baja. Un vínculo activo por instalación. Al salir, invalidar el vínculo autenticado, borrar material de entrega y revalidar al iniciar otra sesión. No utilizar el token como credencial ni enviarlo a otro usuario. |
| notificaciones_cliente y notificaciones_empleado | Añadir clave de evento, recurso y recurso_id opcionales e índice por titular, leída y fecha. Unicidad por titular y evento. Conservar los avisos antiguos sin inventar asociaciones. Tipos explícitos para publicación, aprobación y moderación. Resolver recursos mediante REST revalidando autorización incluso al abrir un aviso antiguo. |
| entregas_aviso | FK a un único aviso de cliente o empleado, canal y clave de idempotencia única por evento y destino. Índice por estado y siguiente intento. Registrar intentos, fecha, motivo tipificado y vencimiento sin OTP, tokens, cuerpo del correo ni datos personales. Generar junto con el evento y procesar tras commit. Revalidar preferencias, vigencia, sesión de dispositivo y visibilidad. Ante resultado ambiguo reconciliar antes de reintentar. No borrar una entrega en curso al limpiar la bandeja. |

Para RF08 y RF10, iniciar con canales externos desactivados hasta consentimiento y configuración válidos. Acordar tiempo de conservación de entregas y eliminación de instalaciones inactivas. No copiar datos reales. No promover el esquema del laboratorio.

1. Guardar los hashes V1–V7, inventario, conteos, intercalación, definidores y permisos. Comprobar espacio libre, crear un respaldo sintético y restaurar en un esquema nuevo aislado. Confirmar lectura y equivalencia antes de migrar.
2. Ejecutar únicamente tras autorización. Ensayar instalación limpia con utf8mb4_unicode_ci y actualización de la copia desde V7. Comprobar claves, CHECK, unicidad en carreras, datos antiguos, Flyway validate, segundo arranque sin pendientes, Hibernate validate y permisos DML.
3. Probar dos cuentas por dispositivo, expiración, pérdida de permiso, desconexión, rollback, duplicado y reintento. Simular aceptación, rechazo, cuota y token inválido antes de habilitar proveedores reales.
4. Ante DDL parcial, aislar la copia fallida y volver a la base V7 preservada con su backend compatible. No asumir rollback DDL, reparar historiales ni modificar migraciones anteriores.


## Render y JDBC

Configurar Root Directory en backend/backend, Dockerfile Path en Dockerfile y Docker Build Context Directory en . respecto a ese directorio. Docker ejecuta bootJar con Gradle Wrapper y copia backend.jar de forma inequívoca. Configurar Health Check Path en /actuator/health. HTTP 200 UP indica que el backend puede consultar la base. HTTP 503 DOWN indica que no puede. El resultado no incluye detalles ni depende de Brevo o Cloudinary. Revisar la rama y los despliegues automáticos antes de aprobar cambios. [Secret Files de Render](https://render.com/docs/docker-secrets)

| Variable | Valor o criterio |
|---|---|
| SPRING_PROFILES_ACTIVE | production |
| SPRING_DATASOURCE_URL | `jdbc:mysql://<HOST_DNS_AIVEN>:28223/savorsync_v34_validation` |
| SPRING_DATASOURCE_USERNAME | `savorsync_v34_backend` |
| SPRING_DATASOURCE_PASSWORD | Secreto del usuario de aplicación |
| APP_JWT_SECRET | Valor custodiado por el propietario. Conservar el mismo valor al actualizar o revertir la imagen si no corresponde rotarlo |
| APP_CORS_ALLOWED_ORIGINS | https://proyecto-savorsync-mobile.vercel.app y únicamente orígenes aprobados |
| APP_FLYWAY_ENABLED | false. El entrypoint de producción fija Flyway desactivado y Hibernate en `validate`. |
| CLOUDINARY_CLOUD_NAME | jflzrtvk |
| CLOUDINARY_API_KEY / CLOUDINARY_API_SECRET | Par de la clave restringida SavorSync-Backend |
| CLOUDINARY_ASSET_FOLDER | foodies |
| BREVO_API_KEY | Secreto restringido de Transactional email |
| BREVO_SENDER_EMAIL / BREVO_SENDER_NAME | Remitente verificado del propietario y SavorSync |
| RENDER_TRUSTED_PROXY_REGEX | Expresión que solo coincide con saltos de ingreso verificados. Por defecto no coincide con ninguna IP. |

Adjuntar aiven-ca.pem en Secret Files. El proceso importa el archivo de runtime /etc/secrets/aiven-ca.pem a un PKCS12 temporal con permisos privados. Connector/J usa ese almacén, VERIFY_IDENTITY y fallback desactivado. Usar el DNS cubierto por el certificado y el puerto verificado de Aiven, `28223`. El entrypoint solo acepta `jdbc:mysql://<host>:<puerto>/savorsync_v34_validation`. Se rechazan `defaultdb`, parámetros, fragmentos, credenciales en la URL, múltiples hosts y sintaxis alternativas. Configurar la conexión por entorno con `SPRING_PROFILES_ACTIVE=production`. El entrypoint fija la URL validada para Spring Boot y Hikari. Conservar las credenciales en variables separadas. El almacén global de Java sigue disponible para HTTPS externo. Nunca copiar certificados ni secretos a las capas de imagen. [Verificación de servidor Connector/J](https://dev.mysql.com/doc/connector-j/en/connector-j-server-authentication.html)

### Configuración admitida en producción

Arrancar la imagen publicada con su entrypoint y `SPRING_PROFILES_ACTIVE=production`. Para el primer administrador, conservar ese perfil y usar el argumento `--savorsync-bootstrap-admin` con la habilitación controlada. Java agrega `bootstrap-admin` internamente. `test` y `development` siguen disponibles para arranques separados.

Spring Boot puede asignar prioridad sobre los archivos empaquetados a variables, propiedades JVM, JSON y argumentos. Sus reglas de perfiles también permiten activar `production` por inclusión, grupo o perfil por defecto. En el arranque administrado, el entrypoint usa únicamente configuración empaquetada y aporta los argumentos que fijan la URL y las opciones de migración y validación. Antes de que Boot lea JSON o imports, el guard rechaza propiedades externas de Spring, Hibernate, Flyway y logging. Para Spring solo admite `SPRING_PROFILES_ACTIVE` y `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME` y `SPRING_DATASOURCE_PASSWORD`. Rechaza variantes de nombres, opciones JVM externas y argumentos de Spring. En Linux comprueba también los nombres originales de las variables con puntos, que el intérprete puede descartar antes de lanzar Java. Después de resolver los perfiles comprueba que `production` procede del entrypoint, antes de inicializar conexiones. [Configuración externa de Spring Boot](https://docs.spring.io/spring-boot/4.1/reference/features/external-config.html) · [Perfiles de Spring Boot](https://docs.spring.io/spring-boot/4.1/reference/features/profiles.html)

Si están presentes en Render, retirar `SPRING_JPA_HIBERNATE_DDL_AUTO`, `SPRING_FLYWAY_ENABLED`, `SPRING_APPLICATION_JSON` y otros overrides heredados incompatibles. Confirmar los valores efectivos de perfil, URL, usuario, referencia al secreto y CA antes del corte.

El límite de confianza es el operador de la imagen y sus montajes. El operador controla el DNS, el CA montado, las credenciales y el proceso. Debe proteger el archivo Secret File y el acceso a inspección del contenedor. Reemplazar el entrypoint, el JAR o la imagen deja el arranque fuera del contrato soportado. Las contraseñas se entregan por entorno o consola interactiva, según la operación.

### Cuentas y permisos verificados en Aiven

Aiven MySQL 8.4.11 tiene `partial_revokes=ON`. El propietario comprobó por conexiones reales los permisos restringidos por esquema y el aislamiento entre `defaultdb` y `savorsync_v34_validation`. Queda verificar en Render qué cuenta, secreto, URL y CA utiliza la imagen desplegada.

| Cuenta | Responsabilidad |
|---|---|
| `savorsync_backend` | Cuenta histórica asociada a `defaultdb`. Mantenerla separada del esquema definitivo. |
| `savorsync_v34_backend` | Cuenta definitiva de Render. DML sobre `savorsync_v34_validation`, sin DDL. |
| `savorsync_v34_migration` | Cuenta separada para Flyway y DDL del esquema definitivo. Conservar `savorsync_v34_migration@%` como definidor de los 31 triggers. |
| `avnadmin` | Administración del servicio y revisión de cuentas y permisos. Mantener sus credenciales fuera de Render. |

Para auditar, consultar primero `SHOW GRANTS` desde cada cuenta o con la identidad administrativa autorizada y el host exacto. Revisar roles y restricciones heredados. Si los permisos efectivos coinciden con la verificación, conservar las cuentas y los grants existentes. El siguiente ejemplo se reserva para una corrección autorizada. Con `partial_revokes=ON`, los guiones bajos son literales en el nombre del esquema y se escriben sin barras invertidas. Sustituir `<HOST_VERIFICADO>` por el host real de la cuenta.

```sql
SHOW GRANTS FOR 'savorsync_v34_backend'@'<HOST_VERIFICADO>';
-- Solo si falta el DML y la corrección está autorizada.
GRANT SELECT, INSERT, UPDATE, DELETE ON `savorsync_v34_validation`.* TO 'savorsync_v34_backend'@'<HOST_VERIFICADO>';
```

Render antepone infraestructura de proxy. El servidor ignora encabezados de clientes directos por defecto. Después de verificar los rangos y la cadena de ingreso, configurar el patrón de Tomcat solo para saltos confiables y comprobar con peticiones que incluyan X-Forwarded-For arbitrario. Con patrón vacío o sin coincidencia, getRemoteAddr conserva el salto inmediato y puede agrupar cuotas de origen; validarlo antes de abrir tráfico. El backend usa los límites de código vigentes de 5 solicitudes aceptadas por identidad y 100 por origen en 60 minutos, pausa de reenvío de 60 segundos, OTP de 15 minutos y cinco errores por desafío. [Ingreso y direcciones en Render](https://render.com/articles/how-render-handles-ddos-attacks)

## Clientes

| Uso | API_BASE_URL y configuración |
|---|---|
| Web local | http://127.0.0.1:8080/api/v1 con ALLOW_LOCAL_HTTP=true. Servir Flutter en http://127.0.0.1:8081 y agregar ese origen al backend local. |
| Emulador Android debug | http://10.0.2.2:8080/api/v1 con ALLOW_LOCAL_HTTP=true. |
| Android físico debug | adb reverse tcp:8080 tcp:8080 y http://127.0.0.1:8080/api/v1 con ALLOW_LOCAL_HTTP=true. |
| Web y Android de producción | https://proyecto-savorsync.onrender.com/api/v1, con HTTPS. |

Vercel usa root mobile y publica build/web. build-vercel.sh descarga Flutter 3.41.9 y verifica su revisión antes de compilar con Dart 3.11.5 y el lockfile. Definir API_BASE_URL de forma explícita por entorno. El cliente muestra un error de configuración si falta o es inválida. Se conserva el esquema actual de rutas Flutter por hash. No se añade rewrite SPA. Revisar base href, flutter_bootstrap.js, assets, consola, CORS y caché/service worker si reaparece el blanco. No promover una Preview por su sola captura.

### Validación local de DEMO-02

Usar MySQL 8.4 aislado con un esquema nuevo en `utf8mb4` y colación `utf8mb4_unicode_ci`. Usar el perfil `test`, declarar `APP_FLYWAY_ENABLED=true` durante la preparación y fijar `APP_CORS_ALLOWED_ORIGINS=http://127.0.0.1:8081` para el navegador local. Restringir la publicación del backend al loopback. Mantener la base de datos y los proveedores de prueba aislados de servicios externos.

Con el backend local respondiendo en `http://127.0.0.1:8080/actuator/health`, ejecutar estos comandos desde `mobile`. La opción Web usa el motor empaquetado para reproducir la prueba sin CDN.

```powershell
flutter run -d chrome --no-pub --no-web-resources-cdn --web-hostname=127.0.0.1 --web-port=8081 --dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1 --dart-define=ALLOW_LOCAL_HTTP=true
flutter run -d <serial-emulador> --no-pub --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1 --dart-define=ALLOW_LOCAL_HTTP=true
```

Para Android físico de depuración, usar `adb reverse tcp:8080 tcp:8080` y el mismo `API_BASE_URL` local que Web. En ambos clientes, abrir «Explorar como visitante» y verificar publicaciones, restaurantes, menú y comentarios disponibles. Volver al login, entrar con las cuentas sintéticas de cada rol, cerrar y reabrir para comprobar la restauración, y confirmar que una sesión cerrada vuelve al login. Verificar registro, reenvío y recuperación con un receptor SMTP local simulado. La regresión Java captura los mensajes con mocks y las pruebas de Cloudinary usan un proveedor simulado. La entrega real y el almacenamiento externo requieren validación autorizada por separado.

## Proveedores

Brevo usa api-key, sender, destinatario y texto vía HTTPS con timeout. Un 201 significa aceptación del proveedor, no entrega al buzón. Usar el historial transaccional para verificar la entrega. Después de un fallo, esperar la cuota de reenvío. Los logs generales muestran solo el resultado clasificado. [API transaccional Brevo](https://developers.brevo.com/reference/send-transac-email)

Cloudinary Java 2.6.0 usa HttpClient 5 y serializa asset_folder como opción firmada. Confirmar modo de carpetas dinámicas y permisos de la clave limitada. Los activos nuevos llevan el tag savorsync_backend_v33 y un public_id único. Para buscar huérfanos, comparar ese tag y la fecha con cloudinary_assets, avatares e imágenes de publicación y restaurante. Excluir recursos históricos, cargas recientes y cualquier URL o public_id referenciado. Hacer revisión manual antes de borrar. Si falla la persistencia, el controlador intenta compensación de ese public_id. Juntar evidencia externa solo después de la aprobación del propietario. [Carpetas Cloudinary](https://cloudinary.com/documentation/folder_modes) · [Serialización del SDK Java](https://github.com/cloudinary/cloudinary_java/releases/tag/2.6.0)
