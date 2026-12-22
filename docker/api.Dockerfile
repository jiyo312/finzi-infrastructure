# Development image for the Finzi API.
# Built from the api/ folder (see docker-compose.yml). The source is bind-mounted
# at runtime, so code changes reload without rebuilding the image.
FROM python:3.14-slim

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# System libraries WeasyPrint needs to make PDFs (Pango for text, plus a font so text shows)
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        libpango-1.0-0 libpangoft2-1.0-0 libharfbuzz-subset0 fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Keep the virtual environment outside /app so the bind mount doesn't hide it
ENV UV_PROJECT_ENVIRONMENT=/opt/venv \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PATH="/opt/venv/bin:$PATH"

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
