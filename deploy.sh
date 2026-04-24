#!/bin/bash
set -euo pipefail

# MemPalace Deployment Script
# This script handles installation and deployment of MemPalace on this machine

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check Python version
check_python() {
    if ! command -v python3 &> /dev/null; then
        log_error "Python 3 is not installed"
        exit 1
    fi

    PYTHON_VERSION=$(python3 --version | awk '{print $2}')
    log_info "Found Python $PYTHON_VERSION"

    # Check if >= 3.9
    MAJOR=$(echo $PYTHON_VERSION | cut -d. -f1)
    MINOR=$(echo $PYTHON_VERSION | cut -d. -f2)

    if [ "$MAJOR" -lt 3 ] || ([ "$MAJOR" -eq 3 ] && [ "$MINOR" -lt 9 ]); then
        log_error "Python 3.9 or higher is required"
        exit 1
    fi
}

# Create virtual environment
setup_venv() {
    log_info "Setting up virtual environment..."

    if [ ! -d "venv" ]; then
        python3 -m venv venv
        log_info "Virtual environment created"
    fi

    source venv/bin/activate
    pip install --upgrade pip setuptools wheel
    pip install -e ".[dev]"
    log_info "Dependencies installed"
}

# Run tests
run_tests() {
    log_info "Running test suite..."
    source venv/bin/activate
    python -m pytest tests/ -v --tb=short
    log_info "All tests passed"
}

# Initialize palace
init_palace() {
    log_info "Initializing MemPalace..."
    source venv/bin/activate
    mempalace init

    # Verify permissions
    PALACE_DIR="$HOME/.mempalace"
    if [ -d "$PALACE_DIR" ]; then
        PERMS=$(stat -f %OLp "$PALACE_DIR" 2>/dev/null || stat -c %a "$PALACE_DIR")
        if [ "$PERMS" != "700" ]; then
            log_warn "Fixing palace directory permissions..."
            chmod 700 "$PALACE_DIR"
        fi

        if [ -f "$PALACE_DIR/config.json" ]; then
            CONFIG_PERMS=$(stat -f %OLp "$PALACE_DIR/config.json" 2>/dev/null || stat -c %a "$PALACE_DIR/config.json")
            if [ "$CONFIG_PERMS" != "600" ]; then
                log_warn "Fixing config file permissions..."
                chmod 600 "$PALACE_DIR/config.json"
            fi
        fi

        log_info "Palace initialized at: $PALACE_DIR"
    fi
}

# Setup systemd service (Linux only)
setup_systemd() {
    if [[ "$OSTYPE" != "linux-gnu"* ]]; then
        log_warn "SystemD setup skipped (Linux only)"
        return
    fi

    log_info "Setting up SystemD service..."

    SERVICE_FILE="$HOME/.config/systemd/user/mempalace-mcp.service"
    mkdir -p "$HOME/.config/systemd/user"

    VENV_PATH="$(pwd)/venv"
    PALACE_PATH="$HOME/.mempalace/palace"

    cat > "$SERVICE_FILE" << EOF
[Unit]
Description=MemPalace MCP Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=$VENV_PATH/bin/mempalace-mcp --palace=$PALACE_PATH
Restart=on-failure
RestartSec=5s
StandardOutput=journal
StandardError=journal
SyslogIdentifier=mempalace-mcp

[Install]
WantedBy=default.target
EOF

    systemctl --user daemon-reload
    log_info "SystemD service installed at: $SERVICE_FILE"
    echo ""
    echo "To start the service, run:"
    echo "  systemctl --user start mempalace-mcp"
    echo ""
    echo "To enable on boot:"
    echo "  systemctl --user enable mempalace-mcp"
    echo ""
    echo "To view logs:"
    echo "  journalctl --user -u mempalace-mcp -f"
}

# Verify installation
verify_install() {
    log_info "Verifying installation..."

    source venv/bin/activate

    # Check CLI works
    if ! mempalace --version &> /dev/null; then
        log_error "MemPalace CLI not working"
        exit 1
    fi

    # Check MCP server works
    if ! mempalace-mcp --help &> /dev/null; then
        log_error "MemPalace MCP server not working"
        exit 1
    fi

    log_info "Installation verified successfully"
}

# Main script
main() {
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "MemPalace Deployment Script"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""

    check_python
    setup_venv
    run_tests
    init_palace
    verify_install
    setup_systemd

    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo -e "${GREEN}✓ MemPalace deployment complete!${NC}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "Next steps:"
    echo "1. Start using MemPalace:"
    echo "   source venv/bin/activate"
    echo "   mempalace search 'your query'"
    echo ""
    echo "2. Add project files:"
    echo "   mempalace mine --project ~/my-project"
    echo ""
    echo "3. View palace structure:"
    echo "   mempalace status"
    echo ""
    echo "For more information, see DEPLOYMENT.md"
}

main "$@"
