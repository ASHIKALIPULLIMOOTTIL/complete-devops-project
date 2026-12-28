# ---- Base image ----
# Small official Python image (Debian "slim" variant).
FROM python:3.12-slim

# Don't write .pyc files; print logs straight away (no buffering).
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Version shown at /version. Override at build time:
#   docker build --build-arg APP_VERSION=1.0.1 ...
ARG APP_VERSION=1.0.0
ENV APP_VERSION=${APP_VERSION}

WORKDIR /app

# Install dependencies first. Docker caches this layer, so it is only
# rebuilt when requirements.txt changes, not on every code change.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy the application code.
COPY app.py .

# Run as a non-root user (security best practice; EKS-friendly).
RUN useradd --create-home --uid 1000 appuser
# Numeric UID so Kubernetes can verify it is not root (runAsNonRoot).
USER 1000

# Documents the port the app listens on (does not publish it).
EXPOSE 5000

# Docker marks the container unhealthy if /health stops answering.
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')" || exit 1

# gunicorn = production WSGI server (Flask's built-in server is for dev only).
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--access-logfile", "-", "app:app"]
