import os
import socket

from flask import Flask, jsonify

app = Flask(__name__)
APP_VERSION = os.environ.get("APP_VERSION", "dev")


@app.route("/")
def home():
    return jsonify(
        message="Hello from ASHIK the Complete DevOps Project!",
        version=APP_VERSION,
        hostname=socket.gethostname(),
    )


@app.route("/health")
def health():
    return jsonify(status="healthy")


@app.route("/version")
def version():
    return jsonify(version=APP_VERSION)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
