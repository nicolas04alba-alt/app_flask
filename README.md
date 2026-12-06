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
├── ci/
│   └── verificar.py      # operación de ejemplo (la usan Jenkins y los servicios en la nube)
├── jenkins/              # instalación repetible de Jenkins (scripts y configuración inicial)
├── .github/workflows/ci.yml  # pipeline de GitHub Actions (nube)
├── Jenkinsfile           # pipeline de Jenkins (servidor propio)
├── .gitlab-ci.yml        # pipeline de GitLab CI/CD (nube)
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

## Integración continua con Jenkins

El `Jenkinsfile` de la raíz define el pipeline. Jenkins consulta el repositorio cada ~2 minutos (**Poll SCM**) y, si hay commits nuevos, ejecuta estas etapas:

| Etapa | Qué hace |
|-------|----------|
| Obtener código | `checkout scm` del repositorio |
| Preparar .env | Copia el `.env` desde la credencial de Jenkins `app-docker-env` (tipo *Secret file*) |
| Construir imagen | `docker compose build --pull` |
| Levantar contenedores | `docker compose up -d --wait` (espera a que `db` esté *healthy*) |
| Operación de ejemplo | `docker compose exec -T app python - < ci/verificar.py`: guarda `"hola docker"` y lo consulta; **sale con código 1 si el resultado no es el esperado** y la construcción falla |
| post failure | Imprime la etapa que falló y los últimos 50 registros de `app` y `db` |
| post cleanup (siempre, al final) | `docker compose down -v --remove-orphans` y borra el `.env`, aunque haya fallado |

Durante la construcción se usa el proyecto Compose `app_ci` y el puerto **5055** (`APP_PORT`), para no chocar con un `docker compose up` de desarrollo en el puerto 5000. Aun así, detén el entorno de desarrollo antes de construir, porque ambos usan la red `red_app`.

### Requisitos

- Windows 10 22H2 / 11, Linux o macOS con **Docker Desktop / Docker Engine** y Compose v2.
- **Java 21** (o 25): Jenkins LTS 2.555.1 y posteriores ya no aceptan Java 17 ni 11.
- **Jenkins LTS** 2.580.2 y **Git** en el `PATH`.
- Puerto **8080** (Jenkins) y **5055** (app durante la construcción) libres.

### Instalación en Windows (repetible, sin administrador)

La carpeta `jenkins/` instala Jenkins portable en `%USERPROFILE%\jenkins` y lo deja configurado:

| Archivo | Qué hace |
|---------|----------|
| `instalar-jenkins.cmd` | Descarga Java 21 (Temurin), `jenkins.war` 2.580.2 (verifica su SHA-256) y los plugins de `plugins.txt` |
| `init.groovy.d/01-seguridad.groovy` | Crea el usuario `admin` (clave aleatoria en `admin-password.txt`), desactiva el registro y el asistente |
| `init.groovy.d/02-credencial.groovy` | Crea la credencial *Secret file* `app-docker-env` desde `app-docker.env` |
| `init.groovy.d/03-tarea.groovy` | Crea la tarea Pipeline `app_docker` (Pipeline script from SCM → `Jenkinsfile`) |
| `iniciar-jenkins.cmd` / `detener-jenkins.cmd` | Inician o detienen Jenkins en `http://localhost:8080` con tu usuario |

1. Tu usuario debe estar en `docker-users` (`net localgroup docker-users <usuario> /add` como administrador, luego cerrar sesión) y Docker Desktop debe estar abierto.
2. Desde la raíz del repositorio:

   ```bat
   jenkins\instalar-jenkins.cmd
   copy .env.example %USERPROFILE%\jenkinspp-docker.env
   ```

   Edita `app-docker.env` y pon una clave propia en `POSTGRES_PASSWORD`.
3. Ejecuta `%USERPROFILE%\jenkins\iniciar-jenkins.cmd`, espera ~1 minuto, entra a `http://localhost:8080` con `admin` y la clave de `admin-password.txt`.
4. Abre la tarea `app_docker` y pulsa **Construir ahora** una vez (registra el disparador Poll SCM). Desde ahí, cada push construye solo.

Jenkins corre con tu cuenta (no como servicio), así que usa tu acceso a Docker Desktop; si reinicias el equipo, vuelve a ejecutar `iniciar-jenkins.cmd`.

En Linux: instala `openjdk-21` y Jenkins desde el repositorio oficial, ejecuta `sudo usermod -aG docker jenkins && sudo systemctl restart jenkins` y crea la credencial y la tarea igual que arriba. El `Jenkinsfile` usa `sh` en Linux/macOS y `bat` en Windows automáticamente.

### Si una construcción falla

1. Abre la construcción en rojo: el log termina con `La construcción FALLÓ en la etapa: <etapa>` y muestra los últimos registros de los contenedores.
2. En *Operación de ejemplo*, la línea `VERIFICACION FALLIDA: ...` dice qué se esperaba y qué se obtuvo.
3. Corrige, haz commit y push: Jenkins vuelve a construir solo en ~2 minutos.

## Integración continua en GitLab CI/CD

`.gitlab-ci.yml` hace lo mismo que el Jenkinsfile en los runners compartidos de GitLab: construye la imagen, levanta los dos contenedores con Docker-in-Docker (`docker:27-dind`), ejecuta `ci/verificar.py` y retira los contenedores en `after_script` (también si falla). Corre en cada push a cualquier rama y en cada merge request.

Configuración (una sola vez):

1. **Settings > CI/CD > Variables > Add variable**: `POSTGRES_PASSWORD`, *Masked*, sin *Protect variable* (para que llegue a ramas no protegidas).
2. La cuenta de GitLab debe estar verificada (teléfono o tarjeta) para usar los runners compartidos; si no, el pipeline falla al instante sin ejecutar jobs.

El resultado se ve en **Build > Pipelines**. Si falla, el log muestra `VERIFICACION FALLIDA: ...` y los registros de los contenedores.

## Integración continua en GitHub Actions

El repositorio se publica también en GitHub (espejo: un mismo `git push` envía a GitLab y a GitHub). `.github/workflows/ci.yml` hace lo mismo que el Jenkinsfile en un runner `ubuntu-24.04`, que ya trae Docker y Docker Compose: construye, levanta, ejecuta `ci/verificar.py` y retira los contenedores en un paso con `if: always()`. Corre en cada push, en cada pull request y a mano (*Run workflow*).

Configuración (una sola vez): **Settings > Secrets and variables > Actions > New repository secret**: `POSTGRES_PASSWORD`.

El resultado se ve en la pestaña **Actions**; cada paso aparece por separado y, si falla, se muestran los registros de los contenedores.
