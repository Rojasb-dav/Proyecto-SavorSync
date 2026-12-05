# V3.6-B · Actualización controlada del backend

Base aprobada: 52c21f16eb9380c2674ae1a139a70b68c244484a. Rama: fix/savorsync-remediation-v3. Verificación local: 5 de diciembre de 2026. P0 sigue abierto.

## Cambios

- El BOM de Spring Boot 4.1.3 gestiona Spring Framework, Security, Hibernate, HikariCP, Jackson, Flyway y Connector/J. El único override nuevo de versión al BOM es Tomcat 11.0.29 para alinear core, EL y WebSocket y cubrir correcciones posteriores al Tomcat 11.0.27 del BOM. Se mantienen Java 17, Gradle 9.4.1, JJWT 0.11.5 y Cloudinary 1.38.0. [Coordenadas del BOM](https://docs.spring.io/spring-boot/4.1/appendix/dependency-versions/coordinates.html) · [Avisos de Tomcat](https://tomcat.apache.org/security-11.html).
- El guard conserva las dos comprobaciones y su orden. Se actualizó la interfaz EnvironmentPostProcessor y su clave en spring.factories. BackendApplication conserva el bootstrap sin servidor web y excluye el servicio de usuarios por defecto en su nueva ubicación. [Guía de migración Spring Boot 4](https://github.com/spring-projects/spring-boot/wiki/Spring-Boot-4.0-Migration-Guide).
- Los mappers de respuestas de seguridad, errores del filtro JWT y payloads de Brevo usan Jackson 3. La compatibilidad de valores por defecto de Jackson 2 de Boot preserva el contrato REST. JJWT sigue con Jackson 2 en runtime. La configuración no habilita polimorfismo. [Jackson en Spring Boot](https://docs.spring.io/spring-boot/4.1/reference/features/json.html).
- Las suites MVC y HTTP usan los módulos de prueba de Boot 4 y MockitoBean/MockitoSpyBean. Se amplió SessionMySqlTest para verificar encabezados de la respuesta autenticada, campos JSON, fecha, subida multipart en Tomcat con Cloudinary simulado y preflight CORS. Las pruebas de MySQL permiten elegir puertos de fixtures locales sin cambiar sus aserciones. El HTTP de Cloudinary sigue probado contra un servidor local y usa ahora Commons Logging 1.3.6, gestionado por Boot.
- Se conservaron el esquema, los controles del entrypoint, TLS, los límites de archivos, el filtro de autorización y las transacciones del flujo existente. Las pruebas de baseline siguen limitadas a los dos casos autorizados y a esquemas sintéticos desechables.

## Evidencia de verificación

| Comprobación | Resultado |
| --- | --- |
| Suite Java en MySQL 8.4.13 | 111 aprobadas, 0 fallos, 0 errores y 0 omitidas. |
| Suite Java en MySQL 8.0.46 | 111 aprobadas, 0 fallos, 0 errores y 0 omitidas con el mismo Connector/J 26.10.0. |
| Entrypoint Linux | 41 comprobaciones aprobadas con la imagen candidata. |
| Migración limpia y DML | V1–V6 correctas, 27 tablas, 35 claves foráneas y 31 triggers en ambos motores. Hibernate arrancó con validate y Open-in-View desactivado. Los fixtures verificaron rechazo de DDL, validaciones por trigger, integridad referencial y rollback. |
| Historial preexistente | La imagen V3.5-C con Flyway 11.15.0 creó y pobló un esquema sintético en cada motor. Al arrancar el candidato dos esquemas quedaron en V6, con cero migraciones repetidas. La comparación verificó las seis filas de historial, incluidos rango, checksum, fecha y tiempo de ejecución, y las filas sintéticas de publicaciones y comentarios antes y después. |
| JAR e imagen | bootJar y Docker Linux correctos. JAR de 65 254 084 bytes. Imagen savorsync-backend:v36b-local, ID sha256:32305ab40d6e8c1b92002c45d5abcd201d9361a7ff1f6b75e8d64037f7554012, 499 110 112 bytes, usuario 10001:10001. |

La primera corrida de integración falló por dos motivos de laboratorio. El esquema inicial de Docker usaba utf8mb4_0900_ai_ci y V5 comparaba columnas con utf8mb4_unicode_ci. Se creó otro esquema aislado con la intercalación canónica documentada. La prueba WebMvcTest necesitaba el starter de pruebas de Spring Security de Boot 4 para activar la infraestructura HttpSecurity. Las corridas completas posteriores pasaron en ambos motores, conservando los casos y las migraciones.

### Inmutabilidad de SQL

| Migración | SHA-256 | Checksum Flyway observado en ambos motores |
| --- | --- | ---: |
| V1 | 12649C6F8F8072540143C58CAA15E42CACEBA24D738E5B34E23B7307CE52536F | 649273393 |
| V2 | 7B5C64923531E08D066ACC8C3AF4E70941E951E1531F2FB027C23C1EB977A959 | 510023184 |
| V3 | D61FED3B58B60555B12ED453A5AB5B01B23AC73944F58AC1ADDD3E31B938B1E8 | -1557068391 |
| V4 | 17C2B49A4A31458F5839316D4E4417FB87FE4198EE556FFD118AE6E0036437E5 | 534775200 |
| V5 | 8C355422A741923B40B246199E6DEDE35EE3A14DA670F80879FB25C91A95B298 | -1040495304 |
| V6 | 1D10B166430976AC804EA5926BE01F34AD3428D1CFEDF3AC0D35DE906B4FF852 | -146368849 |

### Perfil production y capacidad

Con 512 MiB y 0,1 CPU, el primer arranque terminó con código 1 y sin OOM. Connector/J agotó el plazo de conexión después del handshake. Se amplió el plazo acotado del pool de 5 a 15 segundos en application-production.properties. TLS, la política de confianza y la validación de Hibernate se conservaron.

La imagen final inició Tomcat y devolvió health HTTP 200 con ese mismo límite. Spring Boot informó 291,796 s de inicialización y 318,407 s de proceso. Entre el inicio del contenedor y el mensaje de arranque transcurrieron aproximadamente 326,5 s, sin OOM ni reinicios. La primera petición funcional en frío agotó el plazo de 6 s del cliente de prueba. El tiempo de arranque y la latencia inicial son riesgos para un corte en Render Free.

En la imagen final se observaron los rechazos de CA ausente, CA inválida, DNS incompatible, override por argumentos y override por SPRING_APPLICATION_JSON. Los argumentos y el entorno de las pruebas usaron únicamente fixtures locales.

En caliente, los dos JAR de la comparación usaron los mismos datos sintéticos en MySQL 8.4.13. Se compararon los códigos HTTP, las claves, tipos y valores del JSON de éxito y el error 401, con comprobación del formato ISO-8601 UTC del timestamp del error. Se verificaron los encabezados de seguridad de las respuestas del candidato.

| Ruta o flujo | V3.5-C | V3.6-B |
| --- | --- | --- |
| GET /actuator/health | 200 | 200, mismo JSON |
| GET /api/v1/restaurants | 200 | 200, mismo JSON poblado |
| GET /api/v1/posts | 200 | 200, mismo JSON poblado |
| GET /api/v1/posts/{id}/comments | 200 | 200, mismo JSON poblado |
| GET /api/v1/reservations sin sesión | 401 | 401, mismos campos, valores estables y formato de timestamp |
| Cuenta de bootstrap pendiente de OTP | Referencia cubierta en V3.5-C | La orden interactiva sin servidor web creó la cuenta sintética y salió con código 0. Login rechazado con 403 antes de verificar. |
| Modificar estado de restaurante con un Foodie | Contrato de autorización de V3.5-C | 403 en el contenedor con TLS. |
| Multipart de imagen | Contrato file y validación de formato de V3.5-C | Tomcat recibió y decodificó PNG de 640 × 480 y 4677 bytes bajo el límite. MIME declarado incompatible produjo 400 antes de contactar al proveedor. La carga válida produjo 201 en la prueba de Tomcat con Cloudinary simulado. |

MySQL informó TLS_AES_256_GCM_SHA384 para las dos conexiones observadas del usuario DML. En el perfil production se registraron cero inicializaciones de Flyway. Open-in-View conserva false y no emitió advertencias. El arranque y la regresión conservaron Hibernate validate y la detección del dialecto. El contenedor usó UID:GID 10001:10001. Docker stats registró 308 MiB tras comparar los contratos HTTP y 315,1 MiB al finalizar las pruebas de roles y carga, ambos bajo el límite de 512 MiB y 0,1 CPU. Son muestras del laboratorio, no máximos continuos ni mediciones en Render.

### Archivos e inventario

- Backend: build.gradle, BackendApplication.java, ProductionEnvironmentGuard.java, spring.factories, application.properties, application-production.properties, RestSecurityErrors.java, JwtAuthenticationFilter.java y BrevoSecurityEmailProvider.java.
- Pruebas: AuthorizationMvcTest.java, SessionMySqlTest.java, MysqlMigrationValidationTest.java, MysqlPartialSchemaV33Test.java, CloudinaryV33Test.java, BrevoSecurityEmailProviderTest.java, IdentityP04Test.java y JwtAuthenticationFilterTest.java.
- Documentación: README.md, VERSIONES_DEL_PROYECTO.md, este informe y el [inventario de las 94 bibliotecas empaquetadas](INVENTARIO_RUNTIME.md).
- V1–V6, Flutter y los scripts de Docker y entrypoint permanecen intactos. Los esquemas de ensayo, los certificados y las credenciales sintéticas se mantuvieron fuera del repositorio. No hubo pruebas contra Aiven, Render, Vercel, Cloudinary, Brevo ni Firebase.

## Avisos prioritarios

| Avisos | Evaluación del candidato |
| --- | --- |
| CVE-2026-22732 y CVE-2025-22228 | Spring Security 7.1.3 supera las ramas que incluyen las correcciones. Se conserva la validación de 72 bytes UTF-8 previa a BCrypt. La comprobación HTTP agrega Cache-Control: no-store y X-Content-Type-Options: nosniff en una respuesta autenticada con datos. [Encabezados](https://spring.io/security/cve-2026-22732/) · [BCrypt](https://spring.io/security/cve-2025-22228/). |
| CVE-2026-89407 | Las versiones objetivo de Jackson Core 3.1.8 y 2.21.8 superan 3.1.7 y 2.21.7. Se mantiene la compatibilidad de campos numéricos REST. [Aviso de FasterXML](https://github.com/FasterXML/jackson-core/security/advisories/GHSA-p6pp-m3f8-5c89). |
| CVE-2025-48988 y CVE-2025-61795 | Tomcat 11.0.29 incorpora las correcciones de 11.0.8 y 11.0.12. Los límites HTTP de 10 MiB por fichero y 11 MiB por solicitud se mantienen con el límite de partes de Tomcat. [Avisos de Apache](https://tomcat.apache.org/security-11.html) · [Propiedades Servlet](https://docs.spring.io/spring-boot/4.1/appendix/application-properties/index.html). |
| CVE-2025-31650, CVE-2026-24880 y CVE-2025-52520 | Tomcat 11.0.29 supera las correcciones de prioridad HTTP, interpretación de extensiones de fragmentos y tamaños multipart. El repositorio no habilita HTTP/2 en el conector ni límites inusuales del parser multipart. El comportamiento del proxy de Render pertenece a la verificación del despliegue. [Avisos de Apache](https://tomcat.apache.org/security-11.html). |
| CVE-2026-41853 y CVE-2026-41716 | Framework 7.0.11 supera 7.0.8 para la discrepancia multipart. Data Commons 4.1.3 queda fuera del intervalo del caché de propiedades y supera el parche de la rama anterior, 4.0.6. El código usa proyecciones internas. [Framework](https://spring.io/security/cve-2026-41853/) · [Data Commons](https://spring.io/security/cve-2026-41716/). |
| CVE-2026-133325 | La versión candidata está en el rango del aviso. La configuración y el código no usan el clúster Tomcat TLS-PSK afectado. El JAR no incluyó módulos HA/Tribes ni esas clases dentro de tomcat-embed-core. El TLS de JDBC es independiente: conserva VERIFY_IDENTITY, CA, PKCS12 y fallback desactivado. [Aviso de Apache](https://tomcat.apache.org/security-11.html#Fixed_in_Apache_Tomcat_11.0.30). |
| CVE-2025-15467 | El propietario confirmó Aiven Developer-1 con MySQL 8.4.11. Sigue pendiente la confirmación del proveedor sobre el parche OpenSSL para el servicio administrado. El retiro de Free no afecta a ese plan. [Aviso de Oracle](https://dev.mysql.com/community/security/advisories/2026-10-20/). |

## Dictamen

**GO para consolidación del código V3.6-B tras la auditoría independiente. NO-GO para despliegue.** Pasaron la regresión local, la comparación HTTP, la instalación limpia, la preservación del historial y las pruebas TLS. Se mantiene P0 abierto por la latencia del arranque limitado, la necesidad de comprobar el comportamiento real del proxy y de Render, la respuesta pendiente de Aiven y la auditoría completa de bibliotecas complementarias e imagen. No se avanzó a V3.6-C.

## Reversión y límites

En laboratorio, detener el candidato y volver a la imagen V3.5-C verificada con su configuración correspondiente. Conservar esquema, historial Flyway, CA y usuarios. V3.6-B no cambia V1–V6, por lo que la reversión del binario no necesita restauración de datos ni manipulación del historial. Cualquier aprobación de un despliegue depende de la verificación de seguridad posterior, de las pruebas externas autorizadas y de la decisión del propietario.

[Estudio V3.6-A](../V3.6-A/SavorSync-V3.6-A-Arquitectura-2026-11-26.md) · [Inventario y clasificación anteriores](../V3.6-A/SavorSync-V3.6-A-Inventario-y-Triage-2026-11-26.md).
