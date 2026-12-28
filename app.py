import os
import socket

from flask import Flask, jsonify

app = Flask(__name__)

# APP_VERSION is set at build/deploy time (Docker, Kubernetes).
# Changing it later lets you see a new deployment roll out.
APP_VERSION = os.environ.get("APP_VERSION", "1.0.0")


@app.route("/")
def home():
    return jsonify(
        message="Hello from ASHIK the Complete DevOps Project!",
        version=APP_VERSION,
        # In Kubernetes this shows which pod answered the request.
        hostname=socket.gethostname(),
    )


@app.route("/health")
def health():
    # Used later by Docker and Kubernetes health checks.
    return jsonify(status="healthy"), 200


@app.route("/version")
def version():
    return jsonify(version=APP_VERSION)


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    # 0.0.0.0 makes the app reachable from outside a container.
    app.run(host="0.0.0.0", port=port)
