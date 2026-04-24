FROM python:3.12-slim

LABEL maintainer="MemPalace Contributors"
LABEL description="MemPalace MCP Server - Local-first AI memory system"

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    sqlite3 \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN useradd -m -u 1000 mempalace

WORKDIR /app

# Copy source code
COPY --chown=mempalace:mempalace . .

# Create virtual environment
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Install dependencies
RUN pip install --no-cache-dir --upgrade pip setuptools && \
    pip install --no-cache-dir -e .

# Create data directory
RUN mkdir -p /data && \
    chown -R mempalace:mempalace /data && \
    chmod 700 /data

# Switch to non-root user
USER mempalace

# Set working directory
WORKDIR /data

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import socket; socket.create_connection(('127.0.0.1', 9999), timeout=5)" || exit 1

# Expose port (if needed for reverse proxy)
EXPOSE 9999

# Run MCP server
CMD ["mempalace-mcp", "--palace", "/data/palace"]
