# Use a Python image with uv pre-installed
FROM ghcr.io/astral-sh/uv:python3.13-bookworm-slim

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

ENV UV_LINK_MODE=copy
ENV PYTHONUNBUFFERED=1

COPY pyproject.toml uv.lock README.md ./

# Install dependencies (not the project itself yet)
RUN uv sync --no-dev --frozen --no-install-project

COPY . .

# Install the project
RUN uv sync --no-dev --frozen

# Install TruClaw
RUN uv pip install --python /app/.venv/bin/python \
    git+https://github.com/sanjaymk908/trukyc-adk.git@main#subdirectory=truclaw_adk_final

ENV PATH="/app/.venv/bin:$PATH"

EXPOSE 8080

ENTRYPOINT ["adk", "web", "--host", "0.0.0.0", "--port", "8080"]
