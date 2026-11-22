import os

import psycopg2
from flask import Flask, jsonify, request

app = Flask(__name__)


def conectar():
    return psycopg2.connect(
        host=os.environ["DB_HOST"],
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        dbname=os.environ["POSTGRES_DB"],
    )


def crear_tabla():
    conn = conectar()
    with conn, conn.cursor() as cur:
        cur.execute("CREATE TABLE IF NOT EXISTS mensajes (id SERIAL PRIMARY KEY, texto TEXT)")
    conn.close()


@app.get("/")
def inicio():
    return jsonify({"estado": "ok"})


@app.post("/mensajes")
def crear_mensaje():
    datos = request.get_json(silent=True) or {}
    texto = datos.get("texto")
    if not texto:
        return jsonify({"error": "falta el campo 'texto'"}), 400
    conn = conectar()
    with conn, conn.cursor() as cur:
        cur.execute("INSERT INTO mensajes (texto) VALUES (%s) RETURNING id", (texto,))
        nuevo_id = cur.fetchone()[0]
    conn.close()
    return jsonify({"id": nuevo_id, "mensaje": texto}), 201


@app.get("/mensajes")
def listar_mensajes():
    conn = conectar()
    with conn, conn.cursor() as cur:
        cur.execute("SELECT id, texto FROM mensajes ORDER BY id")
        filas = cur.fetchall()
    conn.close()
    return jsonify([{"id": i, "texto": t} for i, t in filas])


crear_tabla()

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
