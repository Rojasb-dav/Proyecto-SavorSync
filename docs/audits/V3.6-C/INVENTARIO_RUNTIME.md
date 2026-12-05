# Inventario del runtime V3.6-C

Consulta del 5 de diciembre de 2026. Artefactos: backend.jar de 66 513 132 bytes e imagen savorsync-backend:v36c-local, ID sha256:78ecd51601257d4bb9b958d0e0aa1808dff71a2a6472a4ef233a7148a8bdb4ee, 514 024 764 bytes. Imagen Temurin 17 Jammy ejecutada con UID:GID 10001:10001.

Las 93 bibliotecas se extraen de BOOT-INF/lib y se correlacionan con el grafo Gradle runtimeClasspath. Los 143 paquetes binarios provienen de dpkg-query. Se consultaron 186 coordenadas con versión exacta en OSV: 93 Maven y 93 paquetes fuente únicos de Ubuntu Jammy. [Auditoría y alcance](SEGURIDAD_RUNTIME.md).

## Bibliotecas en el JAR

- `angus-activation-2.0.3.jar`
- `angus-mail-2.0.5.jar`
- `antlr4-runtime-4.13.2.jar`
- `aspectjweaver-1.9.27.jar`
- `byte-buddy-1.18.17.jar`
- `classmate-1.7.3.jar`
- `cloudinary-core-2.6.0.jar`
- `cloudinary-http5-2.6.0.jar`
- `commons-lang3-3.20.0.jar`
- `commons-logging-1.3.6.jar`
- `flyway-core-12.4.0.jar`
- `flyway-mysql-12.4.0.jar`
- `hibernate-core-7.4.15.Final.jar`
- `hibernate-models-1.1.2.jar`
- `hibernate-validator-9.1.6.Final.jar`
- `HikariCP-7.0.2.jar`
- `httpclient5-5.6.5.jar`
- `httpcore5-5.4.4.jar`
- `httpcore5-h2-5.4.4.jar`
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
- `jjwt-api-0.13.0.jar`
- `jjwt-impl-0.13.0.jar`
- `jjwt-jackson-0.13.0.jar`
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

## Paquetes instalados en la imagen

| Binario | Versión | Fuente | Versión fuente |
| --- | --- | --- | --- |
| `adduser` | `3.118ubuntu5` | `adduser` | `3.118ubuntu5` |
| `apt` | `2.4.15ubuntu0.1` | `apt` | `2.4.15ubuntu0.1` |
| `base-files` | `12ubuntu4.7` | `base-files` | `12ubuntu4.7` |
| `base-passwd` | `3.5.52build1` | `base-passwd` | `3.5.52build1` |
| `bash` | `5.1-6ubuntu1.1` | `bash` | `5.1-6ubuntu1.1` |
| `bsdutils` | `1:2.37.2-4ubuntu3.6` | `util-linux` | `2.37.2-4ubuntu3.6` |
| `ca-certificates` | `20260816ubuntu0.22.04.2` | `ca-certificates` | `20260816ubuntu0.22.04.2` |
| `coreutils` | `8.32-4.1ubuntu1.4` | `coreutils` | `8.32-4.1ubuntu1.4` |
| `curl` | `7.81.0-1ubuntu1.30` | `curl` | `7.81.0-1ubuntu1.30` |
| `dash` | `0.5.11+git20210903+057cd650a4ed-3build1` | `dash` | `0.5.11+git20210903+057cd650a4ed-3build1` |
| `debconf` | `1.5.79ubuntu1` | `debconf` | `1.5.79ubuntu1` |
| `debianutils` | `5.5-1ubuntu2` | `debianutils` | `5.5-1ubuntu2` |
| `diffutils` | `1:3.8-0ubuntu2.1` | `diffutils` | `1:3.8-0ubuntu2.1` |
| `dirmngr` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `dpkg` | `1.21.1ubuntu2.6` | `dpkg` | `1.21.1ubuntu2.6` |
| `e2fsprogs` | `1.46.5-2ubuntu1.2` | `e2fsprogs` | `1.46.5-2ubuntu1.2` |
| `findutils` | `4.8.0-1ubuntu3` | `findutils` | `4.8.0-1ubuntu3` |
| `fontconfig` | `2.13.1-4.2ubuntu5` | `fontconfig` | `2.13.1-4.2ubuntu5` |
| `fontconfig-config` | `2.13.1-4.2ubuntu5` | `fontconfig` | `2.13.1-4.2ubuntu5` |
| `fonts-dejavu-core` | `2.37-2build1` | `fonts-dejavu` | `2.37-2build1` |
| `gcc-12-base:amd64` | `12.3.0-1ubuntu1~22.04.3` | `gcc-12` | `12.3.0-1ubuntu1~22.04.3` |
| `gnupg` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gnupg-l10n` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gnupg-utils` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gpg` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gpg-agent` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gpg-wks-client` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gpg-wks-server` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gpgconf` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gpgsm` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `gpgv` | `2.2.27-3ubuntu2.5` | `gnupg2` | `2.2.27-3ubuntu2.5` |
| `grep` | `3.7-1build1` | `grep` | `3.7-1build1` |
| `gzip` | `1.10-4ubuntu4.2` | `gzip` | `1.10-4ubuntu4.2` |
| `hostname` | `3.23ubuntu2` | `hostname` | `3.23ubuntu2` |
| `init-system-helpers` | `1.62` | `init-system-helpers` | `1.62` |
| `libacl1:amd64` | `2.3.1-1` | `acl` | `2.3.1-1` |
| `libapt-pkg6.0:amd64` | `2.4.15ubuntu0.1` | `apt` | `2.4.15ubuntu0.1` |
| `libassuan0:amd64` | `2.5.5-1build1` | `libassuan` | `2.5.5-1build1` |
| `libattr1:amd64` | `1:2.5.1-1ubuntu0.1` | `attr` | `1:2.5.1-1ubuntu0.1` |
| `libaudit-common` | `1:3.0.7-1ubuntu0.1` | `audit` | `1:3.0.7-1ubuntu0.1` |
| `libaudit1:amd64` | `1:3.0.7-1ubuntu0.1` | `audit` | `1:3.0.7-1ubuntu0.1` |
| `libblkid1:amd64` | `2.37.2-4ubuntu3.6` | `util-linux` | `2.37.2-4ubuntu3.6` |
| `libbrotli1:amd64` | `1.0.9-2ubuntu0.1` | `brotli` | `1.0.9-2ubuntu0.1` |
| `libbz2-1.0:amd64` | `1.0.8-5ubuntu0.1` | `bzip2` | `1.0.8-5ubuntu0.1` |
| `libc-bin` | `2.35-0ubuntu3.18` | `glibc` | `2.35-0ubuntu3.18` |
| `libc6:amd64` | `2.35-0ubuntu3.18` | `glibc` | `2.35-0ubuntu3.18` |
| `libcap-ng0:amd64` | `0.7.9-2.2build3` | `libcap-ng` | `0.7.9-2.2build3` |
| `libcap2:amd64` | `1:2.44-1ubuntu0.22.04.3` | `libcap2` | `1:2.44-1ubuntu0.22.04.3` |
| `libcom-err2:amd64` | `1.46.5-2ubuntu1.2` | `e2fsprogs` | `1.46.5-2ubuntu1.2` |
| `libcrypt1:amd64` | `1:4.4.27-1` | `libxcrypt` | `1:4.4.27-1` |
| `libcurl4:amd64` | `7.81.0-1ubuntu1.30` | `curl` | `7.81.0-1ubuntu1.30` |
| `libdb5.3:amd64` | `5.3.28+dfsg1-0.8ubuntu3` | `db5.3` | `5.3.28+dfsg1-0.8ubuntu3` |
| `libdebconfclient0:amd64` | `0.261ubuntu1` | `cdebconf` | `0.261ubuntu1` |
| `libexpat1:amd64` | `2.4.7-1ubuntu0.9` | `expat` | `2.4.7-1ubuntu0.9` |
| `libext2fs2:amd64` | `1.46.5-2ubuntu1.2` | `e2fsprogs` | `1.46.5-2ubuntu1.2` |
| `libffi8:amd64` | `3.4.2-4` | `libffi` | `3.4.2-4` |
| `libfontconfig1:amd64` | `2.13.1-4.2ubuntu5` | `fontconfig` | `2.13.1-4.2ubuntu5` |
| `libfreetype6:amd64` | `2.11.1+dfsg-1ubuntu0.4` | `freetype` | `2.11.1+dfsg-1ubuntu0.4` |
| `libgcc-s1:amd64` | `12.3.0-1ubuntu1~22.04.3` | `gcc-12` | `12.3.0-1ubuntu1~22.04.3` |
| `libgcrypt20:amd64` | `1.9.4-3ubuntu3.3` | `libgcrypt20` | `1.9.4-3ubuntu3.3` |
| `libgmp10:amd64` | `2:6.2.1+dfsg-3ubuntu1` | `gmp` | `2:6.2.1+dfsg-3ubuntu1` |
| `libgnutls30:amd64` | `3.7.3-4ubuntu1.9` | `gnutls28` | `3.7.3-4ubuntu1.9` |
| `libgpg-error0:amd64` | `1.43-3` | `libgpg-error` | `1.43-3` |
| `libgssapi-krb5-2:amd64` | `1.19.2-2ubuntu0.10` | `krb5` | `1.19.2-2ubuntu0.10` |
| `libhogweed6:amd64` | `3.7.3-1build2` | `nettle` | `3.7.3-1build2` |
| `libidn2-0:amd64` | `2.3.2-2build1` | `libidn2` | `2.3.2-2build1` |
| `libk5crypto3:amd64` | `1.19.2-2ubuntu0.10` | `krb5` | `1.19.2-2ubuntu0.10` |
| `libkeyutils1:amd64` | `1.6.1-2ubuntu3` | `keyutils` | `1.6.1-2ubuntu3` |
| `libkrb5-3:amd64` | `1.19.2-2ubuntu0.10` | `krb5` | `1.19.2-2ubuntu0.10` |
| `libkrb5support0:amd64` | `1.19.2-2ubuntu0.10` | `krb5` | `1.19.2-2ubuntu0.10` |
| `libksba8:amd64` | `1.6.0-2ubuntu0.2` | `libksba` | `1.6.0-2ubuntu0.2` |
| `libldap-2.5-0:amd64` | `2.5.20+dfsg-0ubuntu0.22.04.1` | `openldap` | `2.5.20+dfsg-0ubuntu0.22.04.1` |
| `liblz4-1:amd64` | `1.9.3-2build2` | `lz4` | `1.9.3-2build2` |
| `liblzma5:amd64` | `5.2.5-2ubuntu1.2` | `xz-utils` | `5.2.5-2ubuntu1.2` |
| `libmount1:amd64` | `2.37.2-4ubuntu3.6` | `util-linux` | `2.37.2-4ubuntu3.6` |
| `libncurses6:amd64` | `6.3-2ubuntu0.3` | `ncurses` | `6.3-2ubuntu0.3` |
| `libncursesw6:amd64` | `6.3-2ubuntu0.3` | `ncurses` | `6.3-2ubuntu0.3` |
| `libnettle8:amd64` | `3.7.3-1build2` | `nettle` | `3.7.3-1build2` |
| `libnghttp2-14:amd64` | `1.43.0-1ubuntu0.4` | `nghttp2` | `1.43.0-1ubuntu0.4` |
| `libnpth0:amd64` | `1.6-3build2` | `npth` | `1.6-3build2` |
| `libnsl2:amd64` | `1.3.0-2build2` | `libnsl` | `1.3.0-2build2` |
| `libp11-kit0:amd64` | `0.24.0-6ubuntu0.1` | `p11-kit` | `0.24.0-6ubuntu0.1` |
| `libpam-modules:amd64` | `1.4.0-11ubuntu2.8` | `pam` | `1.4.0-11ubuntu2.8` |
| `libpam-modules-bin` | `1.4.0-11ubuntu2.8` | `pam` | `1.4.0-11ubuntu2.8` |
| `libpam-runtime` | `1.4.0-11ubuntu2.8` | `pam` | `1.4.0-11ubuntu2.8` |
| `libpam0g:amd64` | `1.4.0-11ubuntu2.8` | `pam` | `1.4.0-11ubuntu2.8` |
| `libpcre2-8-0:amd64` | `10.39-3ubuntu0.2` | `pcre2` | `10.39-3ubuntu0.2` |
| `libpcre3:amd64` | `2:8.39-13ubuntu0.22.04.1` | `pcre3` | `2:8.39-13ubuntu0.22.04.1` |
| `libpng16-16:amd64` | `1.6.37-3ubuntu0.7` | `libpng1.6` | `1.6.37-3ubuntu0.7` |
| `libprocps8:amd64` | `2:3.3.17-6ubuntu2.1` | `procps` | `2:3.3.17-6ubuntu2.1` |
| `libpsl5:amd64` | `0.21.0-1.2build2` | `libpsl` | `0.21.0-1.2build2` |
| `libreadline8:amd64` | `8.1.2-1` | `readline` | `8.1.2-1` |
| `librtmp1:amd64` | `2.4+20151223.gitfa8646d.1-2build4` | `rtmpdump` | `2.4+20151223.gitfa8646d.1-2build4` |
| `libsasl2-2:amd64` | `2.1.27+dfsg2-3ubuntu1.2` | `cyrus-sasl2` | `2.1.27+dfsg2-3ubuntu1.2` |
| `libsasl2-modules-db:amd64` | `2.1.27+dfsg2-3ubuntu1.2` | `cyrus-sasl2` | `2.1.27+dfsg2-3ubuntu1.2` |
| `libseccomp2:amd64` | `2.5.3-2ubuntu3~22.04.1` | `libseccomp` | `2.5.3-2ubuntu3~22.04.1` |
| `libselinux1:amd64` | `3.3-1build2` | `libselinux` | `3.3-1build2` |
| `libsemanage-common` | `3.3-1build2` | `libsemanage` | `3.3-1build2` |
| `libsemanage2:amd64` | `3.3-1build2` | `libsemanage` | `3.3-1build2` |
| `libsepol2:amd64` | `3.3-1build1` | `libsepol` | `3.3-1build1` |
| `libsmartcols1:amd64` | `2.37.2-4ubuntu3.6` | `util-linux` | `2.37.2-4ubuntu3.6` |
| `libsqlite3-0:amd64` | `3.37.2-2ubuntu0.8` | `sqlite3` | `3.37.2-2ubuntu0.8` |
| `libss2:amd64` | `1.46.5-2ubuntu1.2` | `e2fsprogs` | `1.46.5-2ubuntu1.2` |
| `libssh-4:amd64` | `0.9.6-2ubuntu0.22.04.8` | `libssh` | `0.9.6-2ubuntu0.22.04.8` |
| `libssl3:amd64` | `3.0.2-0ubuntu1.31` | `openssl` | `3.0.2-0ubuntu1.31` |
| `libstdc++6:amd64` | `12.3.0-1ubuntu1~22.04.3` | `gcc-12` | `12.3.0-1ubuntu1~22.04.3` |
| `libsystemd0:amd64` | `249.11-0ubuntu3.23` | `systemd` | `249.11-0ubuntu3.23` |
| `libtasn1-6:amd64` | `4.18.0-4ubuntu0.2` | `libtasn1-6` | `4.18.0-4ubuntu0.2` |
| `libtinfo6:amd64` | `6.3-2ubuntu0.3` | `ncurses` | `6.3-2ubuntu0.3` |
| `libtirpc-common` | `1.3.2-2ubuntu0.1` | `libtirpc` | `1.3.2-2ubuntu0.1` |
| `libtirpc3:amd64` | `1.3.2-2ubuntu0.1` | `libtirpc` | `1.3.2-2ubuntu0.1` |
| `libudev1:amd64` | `249.11-0ubuntu3.23` | `systemd` | `249.11-0ubuntu3.23` |
| `libunistring2:amd64` | `1.0-1` | `libunistring` | `1.0-1` |
| `libuuid1:amd64` | `2.37.2-4ubuntu3.6` | `util-linux` | `2.37.2-4ubuntu3.6` |
| `libxxhash0:amd64` | `0.8.1-1` | `xxhash` | `0.8.1-1` |
| `libzstd1:amd64` | `1.4.8+dfsg-3build1` | `libzstd` | `1.4.8+dfsg-3build1` |
| `locales` | `2.35-0ubuntu3.18` | `glibc` | `2.35-0ubuntu3.18` |
| `login` | `1:4.8.1-2ubuntu2.2` | `shadow` | `1:4.8.1-2ubuntu2.2` |
| `logsave` | `1.46.5-2ubuntu1.2` | `e2fsprogs` | `1.46.5-2ubuntu1.2` |
| `lsb-base` | `11.1.0ubuntu4` | `lsb` | `11.1.0ubuntu4` |
| `mawk` | `1.3.4.20200120-3` | `mawk` | `1.3.4.20200120-3` |
| `mount` | `2.37.2-4ubuntu3.6` | `util-linux` | `2.37.2-4ubuntu3.6` |
| `ncurses-base` | `6.3-2ubuntu0.3` | `ncurses` | `6.3-2ubuntu0.3` |
| `ncurses-bin` | `6.3-2ubuntu0.3` | `ncurses` | `6.3-2ubuntu0.3` |
| `openssl` | `3.0.2-0ubuntu1.31` | `openssl` | `3.0.2-0ubuntu1.31` |
| `p11-kit` | `0.24.0-6ubuntu0.1` | `p11-kit` | `0.24.0-6ubuntu0.1` |
| `p11-kit-modules:amd64` | `0.24.0-6ubuntu0.1` | `p11-kit` | `0.24.0-6ubuntu0.1` |
| `passwd` | `1:4.8.1-2ubuntu2.2` | `shadow` | `1:4.8.1-2ubuntu2.2` |
| `perl-base` | `5.34.0-3ubuntu1.10` | `perl` | `5.34.0-3ubuntu1.10` |
| `pinentry-curses` | `1.1.1-1build2` | `pinentry` | `1.1.1-1build2` |
| `procps` | `2:3.3.17-6ubuntu2.1` | `procps` | `2:3.3.17-6ubuntu2.1` |
| `readline-common` | `8.1.2-1` | `readline` | `8.1.2-1` |
| `sed` | `4.8-1ubuntu2.1` | `sed` | `4.8-1ubuntu2.1` |
| `sensible-utils` | `0.0.17` | `sensible-utils` | `0.0.17` |
| `sysvinit-utils` | `3.01-1ubuntu1` | `sysvinit` | `3.01-1ubuntu1` |
| `tar` | `1.34+dfsg-1ubuntu0.1.22.04.6` | `tar` | `1.34+dfsg-1ubuntu0.1.22.04.6` |
| `tzdata` | `2026e-0ubuntu0.22.04.1` | `tzdata` | `2026e-0ubuntu0.22.04.1` |
| `ubuntu-keyring` | `2021.03.26` | `ubuntu-keyring` | `2021.03.26` |
| `ucf` | `3.0043` | `ucf` | `3.0043` |
| `usrmerge` | `25ubuntu2` | `usrmerge` | `25ubuntu2` |
| `util-linux` | `2.37.2-4ubuntu3.6` | `util-linux` | `2.37.2-4ubuntu3.6` |
| `wget` | `1.21.2-2ubuntu1.5` | `wget` | `1.21.2-2ubuntu1.5` |
| `zlib1g:amd64` | `1:1.2.11.dfsg-2ubuntu9.2` | `zlib` | `1:1.2.11.dfsg-2ubuntu9.2` |
