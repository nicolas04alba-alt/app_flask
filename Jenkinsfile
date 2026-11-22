// Pipeline de integración continua del proyecto app_docker (Flask + PostgreSQL).
// Obtiene el código, construye la imagen, levanta los dos contenedores,
// ejecuta la operación de ejemplo (falla si el resultado no es el esperado)
// y retira los contenedores, incluso cuando una etapa falla.

// Ejecuta un comando con sh en Linux/macOS y con bat en Windows.
def ejecutar(String comando) {
    if (isUnix()) {
        sh comando
    } else {
        bat comando
    }
}

pipeline {
    agent any

    // Se dispara solo: Jenkins consulta el repositorio cada ~2 minutos
    // y construye únicamente si encuentra commits nuevos.
    triggers {
        pollSCM('H/2 * * * *')
    }

    options {
        skipDefaultCheckout()                // el código se obtiene una sola vez, en la etapa "Obtener código"
        timeout(time: 15, unit: 'MINUTES')   // una construcción colgada no bloquea la cola
        disableConcurrentBuilds()            // dos construcciones no compiten por el mismo puerto
        buildDiscarder(logRotator(numToKeepStr: '30'))
    }

    environment {
        // Nombre de proyecto propio para no tocar los contenedores de desarrollo.
        COMPOSE_PROJECT_NAME = 'app_ci'
        // Puerto publicado en el anfitrión durante la construcción (la app usa 5000 dentro).
        APP_PORT = '5055'
    }

    stages {
        stage('Obtener código') {
            steps {
                script { env.ETAPA = 'Obtener código' }
                checkout scm
                ejecutar 'git log -1 --oneline'
            }
        }

        stage('Preparar .env') {
            steps {
                script { env.ETAPA = 'Preparar .env' }
                // Las credenciales de PostgreSQL viven en Jenkins (credencial "app-docker-env",
                // tipo Secret file), no en el repositorio. Jenkins enmascara su ruta en el log.
                withCredentials([file(credentialsId: 'app-docker-env', variable: 'ENV_FILE')]) {
                    script {
                        if (isUnix()) {
                            sh 'cp "$ENV_FILE" .env'
                        } else {
                            bat 'copy /Y "%ENV_FILE%" .env > nul'
                        }
                    }
                }
            }
        }

        stage('Construir imagen') {
            steps {
                script { env.ETAPA = 'Construir imagen' }
                ejecutar 'docker compose build --pull'
            }
        }

        stage('Levantar contenedores') {
            steps {
                script { env.ETAPA = 'Levantar contenedores' }
                // --wait espera a que db esté healthy y app en ejecución.
                ejecutar 'docker compose up -d --wait'
                ejecutar 'docker compose ps'
            }
        }

        stage('Operación de ejemplo') {
            steps {
                script { env.ETAPA = 'Operación de ejemplo' }
                // Corre dentro del contenedor app: no depende de curl ni de Python en el anfitrión.
                // Si el resultado no es el esperado, el script sale con código 1 y la etapa falla.
                script {
                    if (isUnix()) {
                        sh 'docker compose exec -T app python - < ci/verificar.py'
                    } else {
                        bat 'docker compose exec -T app python - < ci\\verificar.py'
                    }
                }
            }
        }
    }

    post {
        failure {
            echo "La construcción FALLÓ en la etapa: ${env.ETAPA}"
            script {
                // Registros de los contenedores para diagnosticar (no fallan si ya no existen).
                if (isUnix()) {
                    sh 'docker compose logs --no-color --tail=50 || true'
                } else {
                    bat 'docker compose logs --no-color --tail=50 || exit /b 0'
                }
            }
        }
        success {
            echo 'Construcción exitosa: la operación de ejemplo dio el resultado esperado.'
        }
        cleanup {
            // Se ejecuta siempre y DESPUÉS de failure/success (always corre antes que failure,
            // y los logs de diagnóstico saldrían vacíos): retira contenedores, red y volumen
            // para que cada construcción empiece desde cero, y borra el .env copiado.
            script {
                if (isUnix()) {
                    sh 'docker compose down -v --remove-orphans || true'
                    sh 'rm -f .env'
                } else {
                    bat 'docker compose down -v --remove-orphans || exit /b 0'
                    bat 'if exist .env del /Q .env'
                }
            }
        }
    }
}
