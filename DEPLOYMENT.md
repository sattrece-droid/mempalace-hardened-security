# MemPalace Deployment Guide

## Security Fixes Applied

The following security enhancements have been implemented:

1. **Path Validation** - Palace path validation added to prevent path traversal attacks
   - Validates absolute paths and rejects ".." components
   - Applied to both config file and MCP server command-line arguments
   - Location: `config.py:_validate_palace_path()` and `mcp_server.py`

2. **Context Parameter Sanitization** - Search query context parameter now truncated to 1000 chars
   - Prevents unbounded memory consumption from malicious context inputs
   - Location: `mcp_server.py:tool_search()`

3. **Input Validation** - Comprehensive input sanitization already in place
   - `sanitize_name()` - Wing/room names (prevents path traversal, null bytes, special chars)
   - `sanitize_kg_value()` - Knowledge graph entities (prevents null bytes, length limits)
   - `sanitize_content()` - Drawer/diary content (prevents null bytes, 100KB limit)

4. **SQL Injection Prevention** - All database queries use parameterized queries
   - ChromaDB backed by SQLite with PRAGMA WAL mode
   - Foreign key constraints enabled

5. **File Permissions** - Secure defaults for configuration files
   - Config directory: 0o700 (owner only)
   - Config file: 0o600 (owner read/write only)
   - Applied on initialization

## Installation

### Requirements
- Python 3.9 or higher
- 300 MB disk space for embedding model
- SQLite 3.24+ (included with Python)

### Step 1: Clone and Setup

```bash
git clone https://github.com/mempalace/mempalace.git
cd mempalace
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
pip install -e ".[dev]"
```

### Step 2: Verify Installation

```bash
# Run test suite
python -m pytest tests/ -v

# Check version
mempalace --version
```

### Step 3: Initialize Palace

```bash
mempalace init
# This creates ~/.mempalace/config.json and ~/.mempalace/palace/
```

## Deployment Options

### Option A: Local Service (Development)

```bash
# Start the MCP server
mempalace-mcp --palace ~/.mempalace/palace

# In another terminal, use via CLI
mempalace search "your query"
```

### Option B: SystemD Service (Linux/macOS)

Create `/etc/systemd/user/mempalace-mcp.service`:

```ini
[Unit]
Description=MemPalace MCP Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=%h/path/to/venv/bin/mempalace-mcp --palace=%h/.mempalace/palace
Restart=on-failure
RestartSec=5s
StandardOutput=journal
StandardError=journal
SyslogIdentifier=mempalace-mcp

[Install]
WantedBy=default.target
```

Enable and start:
```bash
systemctl --user enable mempalace-mcp
systemctl --user start mempalace-mcp
systemctl --user status mempalace-mcp
```

View logs:
```bash
journalctl --user -u mempalace-mcp -f
```

### Option C: Docker Container

Create `Dockerfile`:

```dockerfile
FROM python:3.12-slim

WORKDIR /app
COPY . .

RUN python -m venv /venv && \
    /venv/bin/pip install -e . && \
    mkdir -p /home/app/.mempalace && \
    chmod 700 /home/app/.mempalace

ENV PATH="/venv/bin:$PATH"
EXPOSE 9999

CMD ["mempalace-mcp", "--palace", "/home/app/.mempalace/palace"]
```

Build and run:
```bash
docker build -t mempalace:latest .
docker run -d \
  --name mempalace \
  -v mempalace-data:/home/app/.mempalace \
  mempalace:latest
```

## Configuration

### Environment Variables

```bash
# Override palace directory
export MEMPALACE_PALACE_PATH=/custom/palace/path

# Select entity detection languages (comma-separated)
export MEMPALACE_ENTITY_LANGUAGES=en,es,fr

# Python interpreter for hooks (auto-detected by default)
export MEMPALACE_PYTHON=/path/to/python3
```

### Config File (~/.mempalace/config.json)

```json
{
  "palace_path": "/home/user/.mempalace/palace",
  "collection_name": "mempalace_drawers",
  "entity_languages": ["en"],
  "topic_wings": [
    "emotions", "consciousness", "memory", 
    "technical", "identity", "family", "creative"
  ],
  "hooks": {
    "silent_save": true,
    "desktop_toast": false
  }
}
```

## Security Checklist

- [ ] Verify file permissions: `ls -la ~/.mempalace/`
- [ ] Check config is readable only by owner: `stat ~/.mempalace/config.json`
- [ ] Validate palace path is absolute: check $MEMPALACE_PALACE_PATH
- [ ] Review logs for path traversal attempts: `journalctl -u mempalace-mcp`
- [ ] Encrypt data at rest (if needed): Use full-disk encryption or LUKS
- [ ] Restrict network access (if exposed): Use firewall rules, TLS reverse proxy

## Performance Tuning

### Memory Usage
- Default embedding model uses ~300 MB
- ChromaDB maintains in-memory index for fast search

### Concurrency
- Single-threaded by design (no race conditions)
- Safe for multiple clients via MCP protocol

### Search Optimization
- Hybrid search: BM25 (keyword) + vector (semantic)
- Caching layer for metadata queries
- Query sanitization prevents prompt injection attacks

## Monitoring

### Health Check

```bash
# Test MCP server is responsive
echo '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' | \
  mempalace-mcp --palace ~/.mempalace/palace
```

### Audit Trail

The system maintains a WAL (write-ahead log) for all operations:
- `~/.mempalace/palace/wal_log.json` - Operation history
- All drawer additions, deletions, and updates are logged
- Includes metadata (wing, room, user, timestamp)

## Troubleshooting

### "Palace not found"
```bash
# Reinitialize
mempalace init
```

### "Path contains traversal"
```bash
# Verify MEMPALACE_PALACE_PATH is absolute
echo $MEMPALACE_PALACE_PATH
# Should be /absolute/path, not relative/path or ~/path
```

### ChromaDB errors
```bash
# Clear and rebuild palace
rm -rf ~/.mempalace/palace
mempalace init
mempalace mine --project ~/my-project
```

### Performance degradation
```bash
# Run maintenance
mempalace repair
# Rebuild search index if corrupted
mempalace reindex
```

## Backup & Recovery

### Backup
```bash
# Full palace backup (includes embeddings)
tar -czf palace-backup-$(date +%Y%m%d).tar.gz ~/.mempalace/palace

# Metadata-only backup (smaller, portable)
sqlite3 ~/.mempalace/palace/knowledge_graph.sqlite3 \
  ".dump" > knowledge_graph_backup.sql
```

### Restore
```bash
# From full backup
tar -xzf palace-backup-20240101.tar.gz -C ~/

# From metadata backup
sqlite3 ~/.mempalace/knowledge_graph.sqlite3 \
  < knowledge_graph_backup.sql
```

## Production Deployment Notes

1. **Storage**: Use fast SSD for ChromaDB (vector operations are I/O intensive)
2. **Backup**: Set up daily backups to cold storage
3. **Monitoring**: Log errors to centralized logging system
4. **Updates**: Test updates in staging before production
5. **Network**: Expose only via TLS-terminating reverse proxy (nginx, caddy)
6. **Secrets**: Never commit API keys or credentials to palace

## Further Reading

- [README.md](README.md) - Project overview
- [CLAUDE.md](CLAUDE.md) - Architecture and conventions
- [MISSION.md](MISSION.md) - Design principles
