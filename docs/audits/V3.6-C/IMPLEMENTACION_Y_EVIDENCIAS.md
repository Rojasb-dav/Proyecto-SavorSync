# V3.6-C · Seguridad complementaria y rendimiento

Base aprobada: 013bf560d76aa076f00bbdcf663f3fa933dc8f47. Rama: fix/savorsync-remediation-v3. Laboratorio: 5 de diciembre de 2026. P0 permanece abierto.

## Implementación

- JJWT API, implementación y adaptador Jackson 0.13.0. Se conservan el secreto UTF-8, HS256, claims, formato compacto y huella de sesión v1:SHA-256. El parser permite únicamente HS256. El emisor histórico no comprimía tokens y el lector actual no activa descompresión. [Publicaciones de JJWT](https://github.com/jwtk/jjwt/releases).
- Cloudinary 2.6.0 con Apache HttpClient 5. La carpeta foodies, firma, identificación de cargas, asociación con el propietario, validación de formatos y compensación se conservan. El transporte configura 15 s para conexión, obtención de conexión del pool y respuesta. La primera prueba detectó que HttpClient 5 no aplica los timeouts por operación heredados. Se corrigió en CloudinaryConfig con la opción timeout del SDK, en segundos.
  [Publicaciones de Cloudinary Java](https://github.com/cloudinary/cloudinary_java/releases) · [Código fuente del transporte 2.6.0](https://repo.maven.apache.org/maven2/com/cloudinary/cloudinary-http5/2.6.0/cloudinary-http5-2.6.0-sources.jar).
- Se acotaron entradas JSON a 1 MiB por documento, 256 KiB por cadena y profundidad de 64. Multipart conserva 10 MiB por archivo, 11 MiB por solicitud, 50 partes y encabezados de parte de 512 bytes. El manejador devuelve el esquema JSON existente con 400 para cuerpos inválidos y 413 para límites excedidos. El JSON REST válido sigue utilizando Jackson 3.
  [Propiedades de Jackson y Tomcat](https://docs.spring.io/spring-boot/4.1/appendix/application-properties/index.html).
- Spring Boot 4.1.3, Java 17, Flyway 12.4.0 y el resto del stack central se conservan. Tomcat 11.0.29 sigue alineado: 11.0.30 figuraba sin publicar y Maven Central devolvió 404. CVE-2026-133325 afecta a clústeres Tomcat con TLS-PSK y TLS 1.3. El backend no configura esa funcionalidad. El TLS JDBC se conserva. [Avisos de Apache Tomcat](https://tomcat.apache.org/security-11.html).
- Se actualizó OpenSSL de Jammy en la etapa de runtime, de 3.0.2-0ubuntu1.30 a 3.0.2-0ubuntu1.31, con verificación del mínimo publicado. La imagen sigue usando un UID sin privilegios y Java 17.0.21.1. [USN-9466-1](https://ubuntu.com/security/notices/USN-9466-1) · [Aviso de Temurin](https://adoptium.net/news/2026/11/temurin-november-2026-cspu-java4shell).

## Rendimiento

Comparación con el mismo equipo, 512 MiB, 0,1 CPU y MySQL 8.4.13 mediante TLS. El trabajo de inicio sigue siendo síncrono para JPA y el chequeo de salud consulta la base. La prueba del candidato limita la compilación escalonada a C1 con TieredStopAtLevel=1. Se conservan heap máximo al 65%, GC elegido por la JVM, pool de cinco conexiones, mínimo una conexión ociosa y plazo de adquisición de 15 s.

En la referencia V3.6-B, la repetición llegó a salud en 366,47 s y la primera lectura funcional tardó 7277 ms. La memoria máxima del cgroup fue 422 215 680 bytes (402,7 MiB), sin OOM ni reinicios. Hikari tardó unos 14 s desde el mensaje de inicio hasta tener la primera conexión. Desde la conexión hasta JPA inicializado pasaron unos 56 s. Desde JPA inicializado hasta Tomcat listo transcurrieron otros 102 s, que incluyen preparación de repositorios, consultas e inicialización restante del contexto. Los intervalos de log delimitan trabajo agregado, sin atribuir el tramo previo a Spring exclusivamente a keytool o a la JVM.

El primer candidato con C1 llegó a salud en 155,45 s, respondió a la primera lectura en 3527 ms y alcanzó 291,1 MiB de pico de cgroup. Este ensayo sirvió para seleccionar la opción JVM. Se reserva la matriz de aceptación para el artefacto final con la configuración corregida de Cloudinary.

### Matriz del artefacto final

Contenedores creados de nuevo para cada repetición. La primera lectura funcional se midió después de salud 200. El pico de memoria y el CPU acumulado provienen del cgroup durante el arranque y el recorrido HTTP. Todas las corridas finales a 0,1 CPU terminaron sin OOM ni reinicios y con dos conexiones Hikari observadas.

| Corrida | CPU asignada | Salud (s) | Primera lectura (ms) | Pico cgroup (MiB) | CPU acumulado (s) | Login (ms) | Rechazo PNG inválido (ms) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| V3.6-B, referencia repetida | 0,1 | 366,47 | 7277 | 402,7 | — | — | — |
| V3.6-C, 1 | 0,1 | 163,89 | 2461 | 282,6 | 17,28 | 3294 | 1088 |
| V3.6-C, 2 | 0,1 | 159,00 | 2975 | 275,7 | 16,96 | 3897 | 963 |
| V3.6-C, 3 | 0,1 | 155,34 | 3069 | 272,5 | 16,63 | 4699 | 1063 |
| V3.6-C, capacidad comparable a Starter | 0,5 | 33,91 | 501 | 280,9 | 17,79 | 712 | 168 |

| Corrida | Restaurantes (ms) | Publicaciones (ms) | Comentarios (ms) | Reservas anónimas (ms) |
| --- | --- | --- | --- | ---: |
| V3.6-B | 134, 198, 103 | 2893, 203, 495 | 897, 401, 202 | 229 |
| V3.6-C, 1 | 77, 6, 95 | 1096, 105, 195 | 497, 102, 199 | 100 |
| V3.6-C, 2 | 184, 97, 100 | 1103, 395, 300 | 797, 203, 200 | 99 |
| V3.6-C, 3 | 190, 97, 7 | 1096, 198, 197 | 597, 108, 196 | 98 |
| V3.6-C, 0,5 CPU | 55, 8, 9 | 194, 15, 73 | 101, 14, 13 | 69 |

Cada grupo aporta tres observaciones consecutivas por ruta, incluida la primera visita a publicaciones o comentarios. El recorrido de imagen del contenedor mide la validación local de un PNG inválido. La carga y eliminación correctas se comprobaron con un proveedor de loopback en Java, fuera de la medición con CPU limitada.

La mediana de arranque fue de 159 s, un 56,6 % menos que en la repetición de V3.6-B. Las tres corridas respetaron los objetivos de primera lectura y memoria. El objetivo de 120 s no se alcanzó a 0,1 CPU. La comparación a 0,5 CPU y 512 MiB llegó a salud en 33,91 s, con dos conexiones, sin OOM ni reinicios. Fue una sola corrida local, útil para decidir cuándo probar más capacidad si el piloto confirma un presupuesto insuficiente.

A partir de la hora de inicio del contenedor y la duración del proceso que informa Spring, el tramo de entrypoint, que incluye generar el truststore, duró aproximadamente 8,7–11,1 s. Desde el inicio de JVM hasta el primer log de Spring pasaron 16,6–20,2 s. El escaneo de repositorios terminó entre 12,7 y 16 s después de ese log. Hikari tardó 4,6–5,5 s en completar el arranque del pool, incluido el establecimiento de la conexión TLS. A partir de ahí, la inicialización y validación JPA tomó 35–46,9 s. Tomcat abrió el puerto 38,9–42,4 s después de JPA, tras preparar repositorios, consultas y el resto del contexto. Estos intervalos agrupan trabajo y no separan el tiempo criptográfico del resto de cada operación.

Se eligió C1 por la mejora observada en el candidato y se conservaron el heap, GC, pool y timeouts existentes. El contraste mide las imágenes completas y no separa la contribución aislada de cada cambio. Los datos cubren arranque y operaciones representativas del prototipo. La capacidad sostenida y la latencia de la red hacia Aiven se deben medir durante el piloto.

## Regresión e integridad

| Verificación | Resultado |
| --- | --- |
| Suite Java completa con MySQL 8.4.13 | 116 aprobadas, 0 fallos, 0 errores y 0 omitidas. |
| Suite Java completa con MySQL 8.0.46 | 116 aprobadas, 0 fallos, 0 errores y 0 omitidas. |
| Cloudinary 2.6.0 | El simulador retuvo la respuesta. Con el timeout de prueba de un segundo configurado en el SDK, el cliente abortó con SocketTimeoutException. El caso terminó en 1,014 s en la corrida de 8.0.46. Se conservaron la carga y eliminación firmadas, el borrado compensatorio y la asociación con el propietario. |
| Base limpia y DML | Las suites cubrieron V1–V6, 27 tablas, 35 claves foráneas, 31 triggers, usuario DML sin DDL, integridad y rollback. La excepción de baseline se limitó a los dos casos sintéticos autorizados. |
| Contratos de seguridad | Se conservan los casos de BCrypt de 72 bytes UTF-8, OTP, revocación, roles, CORS, JSON poblado y privacidad. Se comprobaron encabezados en respuestas autenticadas, 401, 403 y JSON inválido. Multipart devuelve 413 al exceder el límite de partes y limpia temporales. |

Las dos suites finalizaron antes de reanudar el trabajo. Se verificaron sus resúmenes de Gradle y los XML de la última ejecución. No se repitieron.

La imagen definitiva compiló con Docker Linux. El JAR mide 66 513 132 bytes (63,4 MiB). La imagen `savorsync-backend:v36c-local` mide 514 024 764 bytes (490,2 MiB según Docker) y tiene ID `sha256:78ecd51601257d4bb9b958d0e0aa1808dff71a2a6472a4ef233a7148a8bdb4ee`. En V3.6-B, esos tamaños eran 65 254 084 y 499 110 112 bytes. Pasaron las 41 comprobaciones del entrypoint. El inventario final contiene 93 bibliotecas Maven y 143 paquetes binarios Ubuntu. Se comprobó el UID:GID 10001:10001.

En ambos motores, Flyway 12.4.0 validó las seis migraciones existentes que había registrado Flyway 11.15.0 en fixtures sintéticos. Cero migraciones repetidas. La comparación de las capturas anterior y posterior mantuvo checksums, orden, fechas, tiempos y filas de prueba.

| Migración | SHA-256 del archivo | Checksum Flyway observado |
| --- | --- | ---: |
| V1 | 12649C6F8F8072540143C58CAA15E42CACEBA24D738E5B34E23B7307CE52536F | 649273393 |
| V2 | 7B5C64923531E08D066ACC8C3AF4E70941E951E1531F2FB027C23C1EB977A959 | 510023184 |
| V3 | D61FED3B58B60555B12ED453A5AB5B01B23AC73944F58AC1ADDD3E31B938B1E8 | -1557068391 |
| V4 | 17C2B49A4A31458F5839316D4E4417FB87FE4198EE556FFD118AE6E0036437E5 | 534775200 |
| V5 | 8C355422A741923B40B246199E6DEDE35EE3A14DA670F80879FB25C91A95B298 | -1040495304 |
| V6 | 1D10B166430976AC804EA5926BE01F34AD3428D1CFEDF3AC0D35DE906B4FF852 | -146368849 |

La comparación entre V3.6-B y V3.6-C usó ambas imágenes con MySQL 8.4.13 y TLS en el mismo laboratorio. Coincidieron el JSON de salud, restaurantes, publicaciones y comentarios poblados, y sus estados 200. Reservas sin sesión devolvió 401 y una operación de administración con cuenta Foodie devolvió 403. Cada imagen aceptó por HTTP 200 una sesión emitida por la otra con el secreto sintético compartido. El JWT revocado en V3.6-C devolvió 401 en V3.6-B.

El contenedor `production` arrancó como usuario no root contra el esquema definitivo simulado con la cuenta DML y TLS `VERIFY_IDENTITY`. MySQL reportó `TLSv1.3` con `TLS_AES_256_GCM_SHA384` en las dos conexiones observadas. El arranque usó PKCS12 y fallback desactivado. Se rechazaron CA ausente, CA inválida, DNS incompatible, overrides por argumentos y `SPRING_APPLICATION_JSON`. Hibernate completó `validate` con Open-in-View y Flyway desactivados en el servicio.

En un esquema sintético recién preparado, el bootstrap interactivo terminó con código 0, sin levantar Tomcat. Se verificó en MySQL que persistió exactamente un `admin_sistema` sin verificar. La contraseña sintética no apareció en la salida. Las comprobaciones del PID 1, los registros de las corridas de rendimiento, el entorno y el historial de la imagen, y el diff rastreado no detectaron los valores sintéticos buscados ni claves privadas en el artefacto. La auditoría de paquetes se ejecutó sobre la imagen final.

[Inventario del JAR y de la imagen](INVENTARIO_RUNTIME.md) · [Auditoría y riesgos de seguridad](SEGURIDAD_RUNTIME.md).

## Archivos intervenidos

| Área | Archivos |
| --- | --- |
| Dependencias e imagen | `build.gradle`, `Dockerfile`, `docker-entrypoint.sh`. |
| Backend | `JwtUtil.java`, `CloudinaryConfig.java`, `GlobalExceptionHandler.java`, `application.properties`. En `CloudinaryService.java` el diff solo incorpora el salto de línea final. |
| Pruebas | `JwtCompatibilityTest.java`, `CloudinaryV33Test.java`, `SessionMySqlTest.java`. |
| Operación y versión | `README.md`, `VERSIONES_DEL_PROYECTO.md`, runbooks de despliegue y migración, configuración de infraestructura y los tres documentos de esta auditoría. |

Se verificaron los seis hashes y `git diff --check` terminó con código 0. Git avisó sobre LF/CRLF en `build.gradle`. Los documentos intervenidos están en UTF-8 sin BOM. La rama conserva `013bf560d76aa076f00bbdcf663f3fa933dc8f47` y `main` conserva `b3da13aa2981ac66cb857929ddee5d84bed687dd`. El índice queda vacío. Flutter, V1–V6 y los archivos locales del propietario se conservaron.

## Dictamen

- **GO para consolidación.** Se completaron la regresión en ambos motores, la revisión del historial, la compatibilidad bidireccional de JWT y la ejecución aislada de la imagen final.
- **GO condicionado para preparar un piloto controlado.** El propietario debe validar el presupuesto de arranque en Render, la CA y reconexión hacia Aiven y las integraciones reales de correo e imágenes. Si la ventana real es insuficiente con la capacidad gratuita, los datos locales justifican comparar 0,5 CPU antes de exponer tráfico. La actualización de la Preview de Vercel y la verificación del APK siguen en el procedimiento de corte.
- **NO-GO para el despliegue definitivo.** Falta confirmar el estado de CVE-2025-15467 en Aiven mediante el ticket #111109 y completar las verificaciones externas. P0 continúa abierto.

## Reversión

Restaurar la imagen V3.6-B verificada y su configuración. El ID local verificado es `sha256:32305ab40d6e8c1b92002c45d5abcd201d9361a7ff1f6b75e8d64037f7554012`. Usar el digest del registro cuando la imagen esté publicada. Conservar el mismo secreto JWT, la base definitiva, el historial, la CA y los usuarios. El procedimiento evita revertir DDL y mantiene Flyway desactivado en el servicio de aplicación. Comprobar salud, acceso a datos, una sesión vigente y una sesión revocada antes de reabrir tráfico. Ante fallo de salud o TLS, conservar mantenimiento y revisar los registros sanitizados con el proveedor. [Runbook de despliegue](../../PRODUCTION_DEPLOYMENT_RUNBOOK.md).
