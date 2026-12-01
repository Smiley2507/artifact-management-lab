# syntax=docker/dockerfile:1
FROM cgr.dev/chainguard/python:latest-dev@sha256:98a454b333973e5829d56719e22ea0a27588264e905c2884b51d720e8d030c4b AS build
ENV PIP_DISABLE_PIP_VERSION_CHECK=1 PIP_NO_CACHE_DIR=1
WORKDIR /app
RUN python -m venv --without-pip venv
COPY requirements.txt .
# The CodeArtifact index URL embeds a short-lived token, so it is mounted as a secret and never stored in a layer.
RUN --mount=type=secret,id=pip_index_url,uid=65532 \
    PIP_INDEX_URL="$(cat /run/secrets/pip_index_url)" \
    pip --python /app/venv/bin/python install --no-deps -r requirements.txt

FROM cgr.dev/chainguard/python:latest@sha256:996acbcf4149df29073e8063aa0fe504f548eb019c37b80828d1465f9dfdbb54
ARG APP_VERSION=dev
ENV PATH=/app/venv/bin:$PATH PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 APP_VERSION=${APP_VERSION}
WORKDIR /app
COPY --from=build /app/venv venv
COPY app.py .
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=3s CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')"]
ENTRYPOINT ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "2", "app:app"]
