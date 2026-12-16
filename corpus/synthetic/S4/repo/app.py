"""A guestbook. Entries are stored in Postgres; the session cookie is signed with a secret."""
import os

import psycopg2
from flask import Flask, jsonify, request

app = Flask(__name__)
app.secret_key = os.environ["SESSION_SECRET"]


def connection():
    return psycopg2.connect(os.environ["DATABASE_URL"])


@app.route("/entries", methods=["GET"])
def list_entries():
    with connection() as conn, conn.cursor() as cursor:
        cursor.execute("SELECT id, name, message FROM entries ORDER BY id DESC LIMIT 50")
        rows = cursor.fetchall()
    return jsonify([{"id": row[0], "name": row[1], "message": row[2]} for row in rows])


@app.route("/entries", methods=["POST"])
def add_entry():
    body = request.get_json(force=True)
    with connection() as conn, conn.cursor() as cursor:
        cursor.execute("INSERT INTO entries (name, message) VALUES (%s, %s)", (body["name"], body["message"]))
    return jsonify({"status": "created"}), 201


@app.route("/healthz")
def healthz():
    return jsonify({"status": "ok"})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", "8080")))
