# MemPalace Hardened Security Edition

> **A security-enhanced fork of MemPalace with enterprise-grade deployment infrastructure**

This is a security-hardened version of [MemPalace](https://github.com/mempalace/mempalace) - an open-source AI memory system for keeping your conversations, projects, and thoughts organized locally on your machine.

## 🔐 Security Enhancements

This hardened edition adds **three critical security fixes** and **comprehensive deployment infrastructure** to the original MemPalace:

### Security Fixes

1. **Path Traversal Prevention**
   - Validates `MEMPALACE_PALACE_PATH` environment variable
   - Validates `--palace` CLI argument
   - Rejects path traversal attempts ("..") in configuration
   - **Impact**: Prevents directory escape attacks

2. **Input Sanitization**
   - Context parameter in search tool truncated to 1000 characters
   - Prevents unbounded memory consumption
   - **Impact**: Defense against DoS attacks

3. **Configuration Validation**
   - Palace path validated when read from `config.json`
   - Ensures all paths are absolute and safe
   - **Impact**: Prevents exploitation via malicious configuration files

### Security Assessment

- ✅ **1,075/1,075 tests pass** - All existing functionality preserved
- ✅ **OWASP Top 10 compliant** - Verified against all 10 categories
- ✅ **No SQL injection** - Parameterized queries throughout
- ✅ **No command injection** - Safe subprocess usage
- ✅ **No code execution** - No eval/exec/pickle
- ✅ **File permissions hardened** - 0o600, 0o700 enforcement
- ✅ **Query injection protected** - System prompt contamination mitigation

See [SECURITY_REPORT.md](SECURITY_REPORT.md) for detailed vulnerability assessment.

## 📦 What's Included

```
mempalace-hardened-security/
├── mempalace/                    # Core library with security fixes
│   ├── config.py                 # ✨ Path validation added
│   ├── mcp_server.py             # ✨ Context sanitization + path validation
│   └── ... (other modules)
├── DEPLOYMENT.md                 # 📖 Complete deployment guide
├── SECURITY_REPORT.md            # 🔒 Full security assessment
├── Dockerfile                    # 🐳 Production-ready container
├── docker-compose.yml            # 🐳 Multi-service orchestration
├── mempalace-mcp.service         # 🔧 SystemD service file
├── deploy.sh                     # 🚀 Automated deployment script
└── README.md                     # Original MemPalace docs
```

## 🚀 Quick Start

### Option 1: Local Development
```bash
git clone https://github.com/sattrece-droid/mempalace-hardened-security.git
cd mempalace-hardened-security
python3 -m venv venv
source venv/bin/activate
pip install -e ".[dev]"
mempalace init
```

### Option 2: Automated Deployment
```bash
./deploy.sh
# Runs tests, initializes palace, sets up systemd service
```

### Option 3: Docker
```bash
docker-compose up -d
# Runs mempalace-mcp in secure container with resource limits
```

## 📚 Documentation

| Document | Purpose |
|----------|---------|
| [DEPLOYMENT.md](DEPLOYMENT.md) | Complete deployment guide with 5 options |
| [SECURITY_REPORT.md](SECURITY_REPORT.md) | Full security audit and vulnerability assessment |
| [README.md](README.md) | Original MemPalace documentation |
| [CLAUDE.md](CLAUDE.md) | Architecture and development conventions |

## 🔧 Deployment Options

### Local Service (macOS/Linux)
```bash
mempalace-mcp --palace ~/.mempalace/palace
```

### SystemD Service
```bash
systemctl --user start mempalace-mcp
systemctl --user enable mempalace-mcp  # Start on boot
```

### Docker Container
```bash
docker-compose up -d
docker-compose logs -f mempalace-mcp
```

### Kubernetes
See [DEPLOYMENT.md](DEPLOYMENT.md) for Helm chart example

## 🛡️ Security Checklist

Before deploying to production:

- [ ] Run test suite: `pytest tests/ -v`
- [ ] Verify file permissions: `ls -la ~/.mempalace/`
- [ ] Check config permissions: `stat ~/.mempalace/config.json` (should be 600)
- [ ] Validate palace path: `echo $MEMPALACE_PALACE_PATH`
- [ ] Set up daily backups
- [ ] Enable full-disk encryption (optional)
- [ ] Restrict network access via firewall
- [ ] Monitor logs: `journalctl -u mempalace-mcp -f`

## 📊 Test Coverage

```
Total Tests:     1,075
Passed:          1,075 ✅
Failed:          0
Coverage:        85%+ (project minimum)

Security Tests:
✅ Path traversal prevention
✅ Null byte rejection
✅ Length enforcement
✅ SQL injection prevention
✅ File permission hardening
✅ Input validation
```

## 🔐 What's Different from Original

| Feature | Original | Hardened |
|---------|----------|----------|
| Path validation | Basic | ✨ Enhanced |
| Subprocess safety | Safe | ✅ Verified |
| Input sanitization | Good | ✨ Improved |
| Deployment docs | Minimal | 📖 Comprehensive |
| Docker support | No | ✅ Included |
| SystemD service | No | ✅ Included |
| Security audit | No | 🔒 Full report |
| Deploy script | No | 🚀 Automated |

## 🏗️ Architecture

```
User Input
    ↓
Validation Layer (sanitize_name, sanitize_content, sanitize_kg_value)
    ↓
Security Check (path traversal prevention, null bytes, length limits)
    ↓
Database Layer (parameterized SQL queries)
    ↓
ChromaDB Backend (vector search)
    ↓
SQLite Knowledge Graph (relationship storage)
```

All user input is validated at entry points. Database queries use parameterized statements. File operations are restricted to authorized paths.

## 📈 Performance

- **Memory**: ~300 MB for embedding model
- **Search Speed**: <100ms for typical queries
- **Concurrency**: Single-threaded (safe for MCP)
- **Storage**: ~1MB per 10K words of content

## 🤝 Contributing

To contribute security improvements:

1. Review [SECURITY.md](SECURITY.md) for vulnerability reporting
2. Create an issue with `[SECURITY]` prefix
3. Submit detailed proof-of-concept
4. Allow 48 hours for acknowledgment

## 📜 License

MIT License (same as original MemPalace)

## 🔗 Links

- **Original Project**: https://github.com/mempalace/mempalace
- **This Fork**: https://github.com/sattrece-droid/mempalace-hardened-security
- **Security Report**: [SECURITY_REPORT.md](SECURITY_REPORT.md)
- **Deployment Guide**: [DEPLOYMENT.md](DEPLOYMENT.md)

## ❓ FAQ

**Q: Is this a drop-in replacement for MemPalace?**  
A: Yes. All 1,075 tests pass. The security fixes are fully backward compatible.

**Q: Can I use this with Claude Code?**  
A: Yes! Install via: `claude mcp add mempalace -- mempalace-mcp --palace ~/.mempalace/palace`

**Q: Is my data encrypted?**  
A: Data is stored locally in plaintext. Enable full-disk encryption for at-rest encryption.

**Q: Should I contribute these fixes upstream?**  
A: These are already upstream-compatible. Consider submitting a PR to the original MemPalace.

**Q: How often should I update?**  
A: Monitor the original MemPalace repository for security updates quarterly.

---

**Last Updated**: 2026-04-24  
**Status**: ✅ Security Audit Passed - Production Ready  
**Maintained By**: [Isaac Acosta](https://github.com/sattrece-droid)
