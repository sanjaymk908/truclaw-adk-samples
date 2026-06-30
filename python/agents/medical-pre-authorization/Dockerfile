FROM python:3.12-slim
WORKDIR /app

RUN apt-get update && apt-get install -y --fix-missing git curl \
    && rm -rf /var/lib/apt/lists/*

# Install uv
RUN pip install uv

# Install dependencies (no dev/deployment groups)
COPY pyproject.toml uv.lock README.md ./
RUN uv sync --no-dev --frozen --no-install-project

# Copy agent source
COPY . .
RUN uv sync --no-dev --frozen

# ── TruClaw (uncomment to enable) ────────────────────────────────────────────
# RUN pip install git+https://github.com/sanjaymk908/trukyc-adk.git@main#subdirectory=truclaw_adk_final
# RUN truclaw install && python3 -c "import truclaw_adk.autopatch; print('autopatch OK')"
# ─────────────────────────────────────────────────────────────────────────────

EXPOSE 8080
CMD ["/app/.venv/bin/adk", "web", "--host", "0.0.0.0", "--port", "8080", "."]
