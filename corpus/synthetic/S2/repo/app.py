"""A tiny quote-of-the-day API. The quotes are a list in this file; nothing is stored anywhere."""
import os
import random

from flask import Flask, jsonify

app = Flask(__name__)

QUOTES = [
    "Measure twice, cut once.",
    "Well begun is half done.",
    "The best time to plant a tree was twenty years ago.",
]


@app.route("/quote")
def quote():
    return jsonify({"quote": random.choice(QUOTES)})


@app.route("/healthz")
def healthz():
    return jsonify({"status": "ok"})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", "8080")))
