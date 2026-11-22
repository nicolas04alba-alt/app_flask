"""Operación de ejemplo usada por Jenkins como prueba de aceptación.

Se ejecuta DENTRO del contenedor app (python:3.12-slim, solo biblioteca estándar):

    docker compose exec -T app python - < ci/verificar.py

1. Espera a que la API responda en GET /.
2. Guarda un mensaje con POST /mensajes y exige 201 con el mismo texto.
3. Consulta GET /mensajes y exige que el mensaje guardado aparezca con su id.

Termina con código 0 si todo coincide con el resultado esperado y con código 1
si algo no coincide, para que Jenkins marque la construcción como fallida.
"""

import json
import os
import sys
import time
import urllib.error
import urllib.request

BASE = os.environ.get("API_URL", "http://localhost:5000")
TEXTO = os.environ.get("TEXTO_PRUEBA", "hola docker")


def pedir(metodo, ruta, cuerpo=None):
    datos = json.dumps(cuerpo).encode() if cuerpo is not None else None
    req = urllib.request.Request(
        BASE + ruta, data=datos, method=metodo,
        headers={"Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(req, timeout=5) as resp:
            return resp.status, json.loads(resp.read() or b"null")
    except urllib.error.HTTPError as err:
        return err.code, json.loads(err.read() or b"null")


def fallar(motivo):
    print(f"VERIFICACION FALLIDA: {motivo}")
    sys.exit(1)


# 1. Esperar a que la API esté lista (máximo ~30 s)
for intento in range(1, 31):
    try:
        estado, cuerpo = pedir("GET", "/")
        if estado == 200 and cuerpo == {"estado": "ok"}:
            print(f"[1/3] API lista (intento {intento}): {cuerpo}")
            break
    except (urllib.error.URLError, ConnectionError, OSError):
        pass
    time.sleep(1)
else:
    fallar("la API no respondio {'estado': 'ok'} en GET / tras 30 s")

# 2. Guardar un mensaje
estado, creado = pedir("POST", "/mensajes", {"texto": TEXTO})
print(f"[2/3] POST /mensajes -> {estado} {creado}")
if estado != 201:
    fallar(f"se esperaba 201 y se obtuvo {estado}")
if not isinstance(creado, dict) or creado.get("texto") != TEXTO or not isinstance(creado.get("id"), int):
    fallar(f"se esperaba {{'id': <entero>, 'texto': '{TEXTO}'}} y se obtuvo {creado}")

# 3. Consultarlo
estado, lista = pedir("GET", "/mensajes")
print(f"[3/3] GET /mensajes -> {estado} {lista}")
if estado != 200:
    fallar(f"se esperaba 200 y se obtuvo {estado}")
if {"id": creado["id"], "texto": TEXTO} not in (lista or []):
    fallar(f"el mensaje {creado} no aparece en GET /mensajes")

print("VERIFICACION OK: la operacion de ejemplo dio el resultado esperado")
