# Images for the Finzi API, built from the finzi-api/ folder.
#
#   dev:  docker compose (target: dev). The source is bind-mounted at runtime,
#         so code changes reload without rebuilding the image.
#   prod: the default (last) stage. Runtime dependencies and the installed
#         package only, run as a non-root user.
#
#   docker build -f ../finzi-infrastructure/docker/api.Dockerfile -t finzi-api .               # prod
#   docker build -f ../finzi-infrastructure/docker/api.Dockerfile --target dev -t finzi-api:dev .

# ---- base: Python plus the system libraries needed at runtime ----
FROM python:3.14-slim AS base
# System libraries WeasyPrint needs to make PDFs (Pango for text, plus a font so text shows)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libpango-1.0-0 libpangoft2-1.0-0 libharfbuzz-subset0 fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
# Keep the virtual environment outside /app so the dev bind mount doesn't hide it
ENV UV_PROJECT_ENVIRONMENT=/opt/venv \
    PATH="/opt/venv/bin:$PATH" \
    PYTHONUNBUFFERED=1

# ---- dev: editable install with dev dependencies, auto-reload ----
FROM base AS dev
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy
# Install dependencies first, so this layer is cached until uv.lock changes
COPY pyproject.toml uv.lock ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-install-project
# Install the project itself
COPY . .
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen
EXPOSE 8000
# --host 0.0.0.0 makes the server reachable from outside the container
CMD ["fastapi", "dev", "src/finzi_api/main.py", "--host", "0.0.0.0", "--port", "8000"]

# ---- builder: production virtual environment ----
FROM base AS builder
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never
COPY pyproject.toml uv.lock ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-install-project
COPY . .
# --no-editable installs the package into the venv, so the runtime image
# needs only /opt/venv and not the source tree
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --no-editable

# ---- prod: minimal runtime image ----
FROM base AS prod
RUN groupadd --system app && useradd --system --gid app --no-create-home app
COPY --from=builder /opt/venv /opt/venv
USER app
EXPOSE 8000
# --proxy-headers trusts X-Forwarded-* from a load balancer in front of the API
CMD ["uvicorn", "finzi_api.main:app", "--host", "0.0.0.0", "--port", "8000", "--proxy-headers"]
