# SavorSync

**Red social gastronómica de Bogotá.** Los foodies descubren restaurantes, publican reseñas y reservan. Los restaurantes administran su carta, sus reservas y sus resultados desde un panel web.

Proyecto de grado de Ingeniería de Software de la Universidad Manuela Beltrán, conocido en sus primeras versiones como *Foodies*.

**Autores:** David Felipe Rojas Botero y Santiago Antonio Buelvas Chacón · 2026–2027

**Aplicación en línea:** <https://proyecto-savorsync-mobile.vercel.app>

> El servidor usa un plan gratuito que se suspende cuando no recibe visitas. La primera carga puede tardar alrededor de un minuto.

<!-- Capturas: añadir aquí las de la versión final, sin correos ni datos personales. -->

## Qué puede hacer cada perfil

| Perfil | Dónde | Funciones principales |
|---|---|---|
| Visitante | Web y Android | Explorar publicaciones, restaurantes, cartas y promociones |
| Foodie | Web y Android | Publicar reseñas con fotos, comentar, seguir a otros, guardar favoritos, usar el mapa, reservar y presentar PQRS |
| Restaurante | Web | Gestionar local, carta, horarios, galería, promociones y equipo; atender reservas, validar el ingreso con QR y consultar la analítica |
| Moderador | Web | Revisar reportes, ocultar contenido, escalar casos y atender PQRS |
| Administrador | Web | Aprobar cuentas y locales, gestionar usuarios y moderadores, y consultar métricas globales |

## Tecnologías

| Capa | Tecnología |
|---|---|
| Aplicación web y Android | Flutter 3.41.9, Provider, Dio |
| Mapas y ubicación | flutter_map, OpenStreetMap, Geolocator |
| API REST | Java 17, Spring Boot 4.1.3, Spring Security con JWT |
| Tiempo real | WebSockets |
| Base de datos | MySQL 8.4 con migraciones Flyway |
| Imágenes | Cloudinary |
| Correo | Brevo |
| Notificaciones push | Firebase Cloud Messaging |
| Alojamiento | Render (API), Vercel (web), Aiven (base de datos) |

## Arquitectura

```mermaid
flowchart LR
    A["Android · Flutter"] -->|"HTTPS y WebSocket"| API["API · Spring Boot<br/>Render"]
    W["Web · Flutter<br/>Vercel"] -->|"HTTPS y WebSocket"| API
    API --> DB[("MySQL<br/>Aiven")]
    API --> C["Cloudinary<br/>imágenes"]
    API --> B["Brevo<br/>correo"]
    API --> F["Firebase<br/>push"]
    F -.-> A
```

La web y la aplicación Android comparten la misma API y la misma base de datos, así que un cambio hecho en una se ve en la otra.

```text
mobile/            Aplicación Flutter para web y Android
backend/backend/   API REST en Spring Boot y migraciones de la base de datos
docs/              Contratos, permisos, despliegue y evidencias
```

## Ejecutar en local

**Requisitos:** Java 17, Flutter 3.41.9 y MySQL 8.4.

### 1. Base de datos

```sql
CREATE DATABASE savorsync_local CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

Usa esa intercalación: con la que MySQL trae por defecto fallan las migraciones. No ejecutes `schema_foodies_db.sql`, que es el esquema académico original y borra tablas.

### 2. API

Define las variables de [.env.example](.env.example) en tu terminal o editor, con tus propios valores. El archivo es una referencia y no se carga solo. Para una base nueva:

- `SPRING_DATASOURCE_URL` debe apuntar a `savorsync_local`.
- `APP_FLYWAY_ENABLED=true` crea las tablas.
- `APP_CORS_ALLOWED_ORIGINS=http://127.0.0.1:8081` autoriza la web local.

Desde `backend/backend`, en Windows:

```powershell
.\gradlew.bat bootRun
```

La API queda en `http://127.0.0.1:8080/api/v1`.

### 3. Aplicación

Desde `mobile`:

```powershell
flutter pub get
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=8081 --dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1 --dart-define=ALLOW_LOCAL_HTTP=true
```

El correo, las imágenes y las notificaciones push necesitan cuentas propias en cada servicio. Ningún archivo con claves se guarda en el repositorio. Más detalles en [configuración de infraestructura](docs/INFRASTRUCTURE_CONFIGURATION.md).

## Pruebas

```powershell
# Desde backend/backend
.\gradlew.bat test

# Desde mobile
flutter test
flutter analyze
```

Las pruebas de integración con MySQL se omiten si no se configura una base de pruebas desechable.

## Alcance y limitaciones

El alcance académico comprende 11 módulos funcionales (RF01 a RF11), 14 casos de uso y los requisitos no funcionales del manual técnico.

- **iOS:** no se ha probado. En iPhone se puede usar la versión web.
- **Notificaciones push:** solo en Android. En la web, los avisos aparecen dentro de la aplicación.
- **Mapas:** se usa Flutter Map con OpenStreetMap.
- **Restaurantes y personal:** sus paneles funcionan únicamente en la web.
- **Disponibilidad:** depende de los planes gratuitos de los servicios de alojamiento.

## Documentación

- [Contratos de la API](docs/API_CONTRACTS.md)
- [Permisos por perfil](docs/AUTHORIZATION_MATRIX.md)
- [Configuración de infraestructura](docs/INFRASTRUCTURE_CONFIGURATION.md)
- [Despliegue y reversión](docs/PRODUCTION_DEPLOYMENT_RUNBOOK.md)
- [Migraciones, respaldo y recuperación](docs/PRODUCTION_MIGRATION_RUNBOOK.md)
- [Matriz de requisitos](docs/evidencias/demo-06/MATRIZ_REQUERIMIENTOS_064B.md)
- [Historial técnico y evidencias](docs/HISTORIAL_TECNICO.md)
- [Registro de versiones](VERSIONES_DEL_PROYECTO.md)
