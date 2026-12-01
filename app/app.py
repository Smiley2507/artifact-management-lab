import os

from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/")
def index():
    return jsonify(service="fincorp-api", version=os.environ.get("APP_VERSION", "dev"))


@app.get("/health")
def health():
    return jsonify(status="ok")
