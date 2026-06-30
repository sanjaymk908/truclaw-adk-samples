FROM python:3.12-slim
WORKDIR /app

RUN apt-get update && apt-get install -y --fix-missing git curl \
    && rm -rf /var/lib/apt/lists/*

RUN pip install uv

COPY pyproject.toml uv.lock README.md ./
RUN uv sync --no-dev --frozen --no-install-project

COPY . .
RUN uv sync --no-dev --frozen

RUN uv pip install --python /app/.venv/bin/python git+https://github.com/sanjaymk908/trukyc-adk.git@main#subdirectory=truclaw_adk_final

EXPOSE 8080
CMD ["/app/.venv/bin/adk", "web", "--host", "0.0.0.0", "--port", "8080", "."]
