#!/bin/bash

# Skiff Apps Modernization Script
# This script automates the modernization of dependencies and build configuration
# to get the app running with updated packages

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_section() {
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}$1${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
}

# Check if running from correct directory
if [ ! -f "package.json" ]; then
    log_error "This script must be run from the skiff-apps root directory"
    exit 1
fi

# Parse command line arguments
PHASE="${1:-all}"
SKIP_BACKUP="${2:-false}"

show_help() {
    cat << EOF
Skiff Apps Modernization Script

Usage: ./modernize.sh [PHASE] [--skip-backup]

PHASES:
  all             Run all modernization phases (default)
  phase1          Setup and install dependencies only
  phase2          Upgrade React to v18
  phase3          Update TipTap and other dependencies
  phase4          Update security-critical packages
  status          Check current dependency versions

OPTIONS:
  --skip-backup   Skip creating backup of package files

EXAMPLES:
  ./modernize.sh                    # Run all phases
  ./modernize.sh phase1             # Only install dependencies
  ./modernize.sh phase2             # Only upgrade React
  ./modernize.sh all --skip-backup  # Run all without backup

EOF
    exit 0
}

if [ "$PHASE" == "--help" ] || [ "$PHASE" == "-h" ]; then
    show_help
fi

# Function to create backup
create_backup() {
    if [ "$SKIP_BACKUP" == "--skip-backup" ]; then
        log_warning "Skipping backup (--skip-backup flag set)"
        return
    fi

    log_section "Creating Backup"
    BACKUP_DIR="backup_$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$BACKUP_DIR"

    log_info "Backing up package.json files..."
    cp package.json "$BACKUP_DIR/package.json"
    cp skemail-web/package.json "$BACKUP_DIR/skemail-web_package.json" 2>/dev/null || true
    cp calendar-web/package.json "$BACKUP_DIR/calendar-web_package.json" 2>/dev/null || true

    if [ -f "yarn.lock" ]; then
        cp yarn.lock "$BACKUP_DIR/yarn.lock"
    fi

    log_success "Backup created in $BACKUP_DIR/"
}

# Function to check current versions
check_status() {
    log_section "Current Environment Status"

    log_info "Node version:"
    node --version || log_error "Node not found"

    log_info "Yarn version:"
    yarn --version || log_error "Yarn not found"

    log_info "Current React version:"
    grep '"react":' package.json || log_warning "React not found in package.json"

    log_info "Current @tiptap/core version:"
    grep '"@tiptap/core":' package.json || log_warning "TipTap not found"

    log_info "Package manager setting:"
    grep '"packageManager":' package.json || log_warning "packageManager not set"
}

# Phase 1: Setup and Install Dependencies
phase1_setup() {
    log_section "Phase 1: Setup and Install Dependencies"

    # Check Yarn version
    YARN_VERSION=$(yarn --version)
    log_info "Current Yarn version: $YARN_VERSION"

    if [ "$YARN_VERSION" != "4.0.1" ]; then
        log_warning "Yarn version mismatch. Expected 4.0.1, got $YARN_VERSION"
        log_info "Attempting to set Yarn version to 4.0.1..."
        yarn set version 4.0.1 || {
            log_error "Failed to update Yarn. Continuing with current version..."
        }
    fi

    log_info "Installing dependencies (this may take a while)..."
    if yarn install; then
        log_success "Dependencies installed successfully"
    else
        log_error "Dependency installation failed. Check errors above."
        log_info "You may need to resolve network or proxy issues."
        log_info "Try running: yarn install --network-timeout 100000"
        return 1
    fi

    log_info "Building shared libraries..."
    if yarn build:lib; then
        log_success "Shared libraries built successfully"
    else
        log_error "Library build failed. Check errors above."
        return 1
    fi

    log_success "Phase 1 completed!"
}

# Phase 2: Upgrade React to v18
phase2_react() {
    log_section "Phase 2: Upgrading React to v18"

    log_info "Updating React in root package.json..."

    # Update root package.json
    if command -v jq &> /dev/null; then
        # Use jq if available for safer JSON editing
        jq '.dependencies.react = "^18.2.0" |
            .dependencies["react-dom"] = "^18.2.0" |
            .dependencies["react-is"] = "^18.2.0" |
            .devDependencies["@types/react"] = "^18.2.0" |
            .devDependencies["@types/react-dom"] = "^18.2.0" |
            .devDependencies["@types/react-is"] = "^18.2.0" |
            .devDependencies["@testing-library/react"] = "^13.4.0" |
            .resolutions["@types/react"] = "^18.2.0"' \
            package.json > package.json.tmp && mv package.json.tmp package.json

        log_success "Updated package.json with jq"
    else
        # Fallback to sed if jq not available
        log_warning "jq not found, using sed (less reliable)"
        sed -i 's/"react": "17\.0\.2"/"react": "^18.2.0"/' package.json
        sed -i 's/"react-dom": "17\.0\.2"/"react-dom": "^18.2.0"/' package.json
        sed -i 's/"react-is": "17\.0\.2"/"react-is": "^18.2.0"/' package.json
        sed -i 's/"@types\/react": "17\.0\.30"/"@types\/react": "^18.2.0"/' package.json
        sed -i 's/"@types\/react-dom": "17\.0\.9"/"@types\/react-dom": "^18.2.0"/' package.json
        sed -i 's/"@types\/react-is": "17\.0\.2"/"@types\/react-is": "^18.2.0"/' package.json
        sed -i 's/"@testing-library\/react": "12\.1\.2"/"@testing-library\/react": "^13.4.0"/' package.json
        sed -i 's/"@types\/react": "\^17\.0\.44"/"@types\/react": "^18.2.0"/' package.json
    fi

    log_info "Installing React 18 dependencies..."
    if yarn install; then
        log_success "React 18 installed successfully"
    else
        log_error "React 18 installation failed"
        return 1
    fi

    log_info "Rebuilding libraries with React 18..."
    if yarn build:lib; then
        log_success "Libraries rebuilt successfully"
    else
        log_warning "Library rebuild failed. Manual intervention may be needed."
    fi

    log_success "Phase 2 completed!"
    log_warning "IMPORTANT: You'll need to update ReactDOM.render to ReactDOM.createRoot"
    log_warning "Check skemail-web/src/index.tsx and other entry points"
}

# Phase 3: Update TipTap and Dependencies
phase3_tiptap() {
    log_section "Phase 3: Updating TipTap to Stable Versions"

    log_info "Updating TipTap packages from beta to stable 2.x..."

    # Update TipTap packages
    if command -v jq &> /dev/null; then
        jq '.dependencies["@tiptap/core"] = "^2.1.0" |
            .dependencies["@tiptap/react"] = "^2.1.0" |
            .dependencies["@tiptap/extension-blockquote"] = "^2.1.0" |
            .dependencies["@tiptap/extension-bold"] = "^2.1.0" |
            .dependencies["@tiptap/extension-bullet-list"] = "^2.1.0" |
            .dependencies["@tiptap/extension-code"] = "^2.1.0" |
            .dependencies["@tiptap/extension-document"] = "^2.1.0" |
            .dependencies["@tiptap/extension-dropcursor"] = "^2.1.0" |
            .dependencies["@tiptap/extension-hard-break"] = "^2.1.0" |
            .dependencies["@tiptap/extension-heading"] = "^2.1.0" |
            .dependencies["@tiptap/extension-highlight"] = "^2.1.0" |
            .dependencies["@tiptap/extension-history"] = "^2.1.0" |
            .dependencies["@tiptap/extension-image"] = "^2.1.0" |
            .dependencies["@tiptap/extension-italic"] = "^2.1.0" |
            .dependencies["@tiptap/extension-link"] = "^2.1.0" |
            .dependencies["@tiptap/extension-list-item"] = "^2.1.0" |
            .dependencies["@tiptap/extension-ordered-list"] = "^2.1.0" |
            .dependencies["@tiptap/extension-paragraph"] = "^2.1.0" |
            .dependencies["@tiptap/extension-placeholder"] = "^2.1.0" |
            .dependencies["@tiptap/extension-strike"] = "^2.1.0" |
            .dependencies["@tiptap/extension-text"] = "^2.1.0" |
            .dependencies["@tiptap/extension-underline"] = "^2.1.0"' \
            package.json > package.json.tmp && mv package.json.tmp package.json

        log_success "Updated TipTap packages with jq"
    else
        log_warning "jq not found, skipping TipTap updates (use yarn upgrade-interactive)"
    fi

    log_info "Installing updated TipTap packages..."
    if yarn install; then
        log_success "TipTap packages installed successfully"
    else
        log_error "TipTap installation failed"
        return 1
    fi

    log_success "Phase 3 completed!"
}

# Phase 4: Security Updates
phase4_security() {
    log_section "Phase 4: Security Updates"

    log_info "Updating security-critical packages..."

    if command -v jq &> /dev/null; then
        jq '.dependencies.axios = "^1.6.0" |
            .dependencies.dompurify = "^3.0.0" |
            .dependencies.semver = "^7.5.4"' \
            package.json > package.json.tmp && mv package.json.tmp package.json

        log_success "Updated security packages"
    else
        log_warning "jq not found, using sed"
        sed -i 's/"axios": "\^0\.27\.2"/"axios": "^1.6.0"/' package.json
        sed -i 's/"dompurify": "2\.3\.10"/"dompurify": "^3.0.0"/' package.json
        sed -i 's/"semver": "\^7\.5\.2"/"semver": "^7.5.4"/' package.json
    fi

    log_info "Installing security updates..."
    if yarn install; then
        log_success "Security updates installed successfully"
    else
        log_error "Security update installation failed"
        return 1
    fi

    log_success "Phase 4 completed!"
}

# Main execution
main() {
    log_section "Skiff Apps Modernization Script"
    log_info "Phase: $PHASE"

    case "$PHASE" in
        status)
            check_status
            ;;
        phase1)
            create_backup
            phase1_setup
            ;;
        phase2)
            create_backup
            phase2_react
            ;;
        phase3)
            create_backup
            phase3_tiptap
            ;;
        phase4)
            create_backup
            phase4_security
            ;;
        all)
            create_backup
            check_status
            phase1_setup || exit 1
            phase2_react || exit 1
            phase3_tiptap || exit 1
            phase4_security || exit 1

            log_section "All Phases Completed!"
            log_success "Modernization complete!"
            log_info ""
            log_info "Next steps:"
            log_info "1. Review migration notes in MODERNIZATION.md"
            log_info "2. Update React 18 API calls (ReactDOM.createRoot)"
            log_info "3. Run tests: yarn workspace skemail-web test"
            log_info "4. Start dev server: yarn dev"
            log_info "5. Open http://localhost:4200/mail/inbox"
            ;;
        *)
            log_error "Unknown phase: $PHASE"
            show_help
            ;;
    esac
}

# Run main function
main
