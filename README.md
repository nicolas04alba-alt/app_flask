# Mensajes API — Flask + PostgreSQL con Docker Compose

Mini proyecto con dos contenedores comunicados entre sí:

- **app**: API REST en Python 3.12 (Flask + psycopg2), con su propio `Dockerfile`.
- **db**: PostgreSQL 16 (imagen oficial `postgres:16-alpine`).

## Requisitos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (o Docker Engine) con **Docker Compose v2** (`docker compose version`).
- Git.
- El puerto **5000** libre en tu máquina.

## Estructura

```
.
├── app/
│   ├── app.py
│   ├── requirements.txt
│   └── Dockerfile
├── docker-compose.yml
├── .env.example
├── .gitignore
└── README.md
```

## Levantar el sistema desde cero

1. Clonar el repositorio:

   ```bash
   git clone <URL_DEL_REPOSITORIO>
   cd <carpeta_del_repositorio>
   ```

2. Crear el archivo `.env` a partir de `.env.example`:

   ```bash
   cp .env.example .env          # Linux / macOS / Git Bash
   Copy-Item .env.example .env   # PowerShell
   ```

   El archivo `.env` debe contener estas variables (cambia la contraseña si quieres):

   | Variable            | Ejemplo              | Para qué sirve                              |
   |---------------------|----------------------|---------------------------------------------|
   | `POSTGRES_USER`     | `usuario`            | Usuario de PostgreSQL                       |
   | `POSTGRES_PASSWORD` | `cambiar_esta_clave` | Contraseña de ese usuario                   |
   | `POSTGRES_DB`       | `mensajes_db`        | Nombre de la base de datos                  |
   | `DB_HOST`           | `db`                 | Host de la BD = nombre del servicio en Compose |

   > `.env` está en `.gitignore`: **nunca** se sube al repositorio.

3. Construir y levantar los contenedores:

   ```bash
   docker compose up --build -d
   ```

4. Comprobar que ambos están corriendo y que `db` está `healthy`:

   ```bash
   docker compose ps
   ```

## Operación de ejemplo

### Con curl (Linux / macOS / Git Bash)

```bash
curl http://localhost:5000/
curl -X POST http://localhost:5000/mensajes -H "Content-Type: application/json" -d '{"texto": "hola docker"}'
curl http://localhost:5000/mensajes
```

### Con Invoke-RestMethod (PowerShell)

```powershell
Invoke-RestMethod http://localhost:5000/
Invoke-RestMethod -Method Post -Uri http://localhost:5000/mensajes -ContentType "application/json" -Body '{"texto": "hola docker"}'
Invoke-RestMethod http://localhost:5000/mensajes
```

### Resultado esperado

```json
{"estado": "ok"}
{"id": 1, "texto": "hola docker"}
[{"id": 1, "texto": "hola docker"}]
```

Si envías un POST sin el campo `texto`, la API responde **400** con `{"error": "falta el campo 'texto'"}`.

### Endpoints

| Método | Ruta        | Descripción                                   |
|--------|-------------|-----------------------------------------------|
| GET    | `/`         | Estado de la API → `{"estado": "ok"}`         |
| POST   | `/mensajes` | Guarda `{"texto": "..."}` → 201 `{"id", "texto"}` |
| GET    | `/mensajes` | Lista todos los mensajes guardados            |

## Detener el sistema

```bash
docker compose down       # detiene y elimina los contenedores (los datos se conservan)
docker compose down -v    # además borra el volumen datos_db (se pierden los datos)
```

## Cómo funciona

### Red

Los dos servicios están en una red personalizada llamada **`red_app`**. Docker incluye un DNS interno en esa red, así que la app se conecta a la base de datos usando el **nombre del servicio** (`DB_HOST=db`) y nunca una IP. Solo `app` publica el puerto 5000 al host; `db` no publica puertos, por lo que solo es accesible desde dentro de la red.

### Orden de arranque

`db` tiene un *healthcheck* que ejecuta `pg_isready` cada 5 segundos. `app` declara `depends_on` con `condition: service_healthy`, de modo que Compose no arranca la app hasta que PostgreSQL acepta conexiones. Al iniciar, la app crea la tabla `mensajes` si no existe. Los datos se guardan en el volumen nombrado **`datos_db`**, que sobrevive a `docker compose down`.

## Errores comunes

| Síntoma | Causa | Solución |
|---------|-------|----------|
| `env file ... .env not found` | No se creó el archivo `.env` | Copiar `.env.example` a `.env` (paso 2) |
| `Bind for 0.0.0.0:5000 failed: port is already allocated` | Otro programa usa el puerto 5000 | Cerrar ese programa, o cambiar `"5000:5000"` por `"5001:5000"` en `docker-compose.yml` y usar `http://localhost:5001` |
| `password authentication failed for user ...` | Se cambiaron las credenciales del `.env` después del primer arranque; el volumen guarda las credenciales antiguas | `docker compose down -v` y luego `docker compose up --build -d` (borra los datos) |
| `error during connect ... docker daemon is not running` / `open //./pipe/docker_engine` | Docker Desktop no está iniciado | Abrir Docker Desktop, esperar a que diga *Engine running* y repetir el comando |
