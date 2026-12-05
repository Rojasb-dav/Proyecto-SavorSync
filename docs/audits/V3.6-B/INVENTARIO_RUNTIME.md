# V3.6-B · Inventario del JAR

Elaborado el 5 de diciembre de 2026 a partir de las 94 bibliotecas incorporadas en BOOT-INF/lib de backend.jar. El inventario corresponde al artefacto ejecutable, excluye dependencias exclusivas de prueba y no representa los paquetes del sistema operativo de la imagen. [Implementación y evidencia](IMPLEMENTACION_Y_EVIDENCIAS.md).

| Componente | Versión empaquetada o usada |
| --- | --- |
| Java / Gradle | Java 17 / Gradle 9.4.1 |
| Spring Boot / Framework / Security | 4.1.3 / 7.0.11 / 7.1.3 |
| Spring Data JPA y Commons / Hibernate ORM | 4.1.3 / 7.4.15.Final |
| Tomcat Core, EL y WebSocket | 11.0.29, un override coordinado al BOM |
| Jackson Core y Databind | 3.1.8 para REST y 2.21.8 para JJWT |
| Flyway Core y MySQL / Connector/J / HikariCP | 12.4.0 / 26.10.0 / 7.0.2 |
| JJWT / Cloudinary Java | 0.11.5 / 1.38.0 |
| Commons Logging / Logback | 1.3.6 / 1.5.38 |

El classpath conserva los dos espacios de nombres de Jackson. El BOM aporta com.fasterxml.jackson y tools.jackson. Spring Framework 7 utiliza Commons Logging 1.3.6. Spring JCL y Commons Logging 1.2 están ausentes del JAR. [BOM administrado de Spring Boot 4.1](https://docs.spring.io/spring-boot/4.1/appendix/dependency-versions/coordinates.html).

## Bibliotecas empaquetadas

- `angus-activation-2.0.3.jar`
- `angus-mail-2.0.5.jar`
- `antlr4-runtime-4.13.2.jar`
- `aspectjweaver-1.9.27.jar`
- `byte-buddy-1.18.17.jar`
- `classmate-1.7.3.jar`
- `cloudinary-core-1.38.0.jar`
- `cloudinary-http44-1.38.0.jar`
- `commons-codec-1.21.0.jar`
- `commons-lang3-3.20.0.jar`
- `commons-logging-1.3.6.jar`
- `flyway-core-12.4.0.jar`
- `flyway-mysql-12.4.0.jar`
- `hibernate-core-7.4.15.Final.jar`
- `hibernate-models-1.1.2.jar`
- `hibernate-validator-9.1.6.Final.jar`
- `HikariCP-7.0.2.jar`
- `httpclient-4.4.jar`
- `httpcore-4.4.16.jar`
- `httpmime-4.4.jar`
- `istack-commons-runtime-4.1.2.jar`
- `jackson-annotations-2.21.jar`
- `jackson-core-2.21.8.jar`
- `jackson-core-3.1.8.jar`
- `jackson-databind-2.21.8.jar`
- `jackson-databind-3.1.8.jar`
- `jakarta.activation-api-2.1.4.jar`
- `jakarta.annotation-api-3.0.0.jar`
- `jakarta.inject-api-2.0.1.jar`
- `jakarta.mail-api-2.1.5.jar`
- `jakarta.persistence-api-3.2.0.jar`
- `jakarta.transaction-api-2.0.1.jar`
- `jakarta.validation-api-3.1.1.jar`
- `jakarta.xml.bind-api-4.0.5.jar`
- `jaxb-core-4.0.9.jar`
- `jaxb-runtime-4.0.9.jar`
- `jboss-logging-3.6.3.Final.jar`
- `jjwt-api-0.11.5.jar`
- `jjwt-impl-0.11.5.jar`
- `jjwt-jackson-0.11.5.jar`
- `jspecify-1.0.1.jar`
- `jul-to-slf4j-2.0.20.jar`
- `log4j-api-2.25.5.jar`
- `log4j-to-slf4j-2.25.5.jar`
- `logback-classic-1.5.38.jar`
- `logback-core-1.5.38.jar`
- `micrometer-commons-1.17.3.jar`
- `micrometer-observation-1.17.3.jar`
- `mysql-connector-j-26.10.0.jar`
- `slf4j-api-2.0.20.jar`
- `snakeyaml-2.6.jar`
- `spring-aop-7.0.11.jar`
- `spring-aspects-7.0.11.jar`
- `spring-beans-7.0.11.jar`
- `spring-boot-4.1.3.jar`
- `spring-boot-autoconfigure-4.1.3.jar`
- `spring-boot-data-commons-4.1.3.jar`
- `spring-boot-data-jpa-4.1.3.jar`
- `spring-boot-flyway-4.1.3.jar`
- `spring-boot-hibernate-4.1.3.jar`
- `spring-boot-http-converter-4.1.3.jar`
- `spring-boot-jackson-4.1.3.jar`
- `spring-boot-jarmode-tools-4.1.3.jar`
- `spring-boot-jdbc-4.1.3.jar`
- `spring-boot-jpa-4.1.3.jar`
- `spring-boot-mail-4.1.3.jar`
- `spring-boot-persistence-4.1.3.jar`
- `spring-boot-security-4.1.3.jar`
- `spring-boot-servlet-4.1.3.jar`
- `spring-boot-sql-4.1.3.jar`
- `spring-boot-tomcat-4.1.3.jar`
- `spring-boot-transaction-4.1.3.jar`
- `spring-boot-validation-4.1.3.jar`
- `spring-boot-webmvc-4.1.3.jar`
- `spring-boot-web-server-4.1.3.jar`
- `spring-context-7.0.11.jar`
- `spring-context-support-7.0.11.jar`
- `spring-core-7.0.11.jar`
- `spring-data-commons-4.1.3.jar`
- `spring-data-jpa-4.1.3.jar`
- `spring-expression-7.0.11.jar`
- `spring-jdbc-7.0.11.jar`
- `spring-orm-7.0.11.jar`
- `spring-security-config-7.1.3.jar`
- `spring-security-core-7.1.3.jar`
- `spring-security-crypto-7.1.3.jar`
- `spring-security-web-7.1.3.jar`
- `spring-tx-7.0.11.jar`
- `spring-web-7.0.11.jar`
- `spring-webmvc-7.0.11.jar`
- `tomcat-embed-core-11.0.29.jar`
- `tomcat-embed-el-11.0.29.jar`
- `tomcat-embed-websocket-11.0.29.jar`
- `txw2-4.0.9.jar`
