#!/bin/bash

# install.sh - Installer for Gtk4Tcl
# This script handles building, documentation generation, and installation.

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}Gtk4Tcl Installation Script${NC}"
echo "--------------------------------"

# 1. Check Dependencies
echo -e "${BLUE}Checking dependencies...${NC}"
MISSING_DEPS=()

check_dep() {
    if ! pkg-config --exists "$1"; then
        MISSING_DEPS+=("$1")
    fi
}

check_dep "gtk4"
check_dep "libffi"
check_dep "tcl8.6"
check_dep "libspelling-1"

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${RED}Missing dependencies: ${MISSING_DEPS[*]}${NC}"
    echo "Please install them using: sudo apt-get install libgtk-4-dev libffi-dev tcl-dev"
    read -p "Would you like me to try installing them for you? (y/N) " install_resp
    if [[ "$install_resp" =~ ^[Yy]$ ]]; then
        sudo apt-get update && sudo apt-get install -y gcc make pkg-config tcl-dev libgtk-4-dev libffi-dev libspelling-1-dev
    else
        echo "Exiting installation."
        exit 1
    fi
else
    echo -e "${GREEN}All dependencies found.${NC}"
fi

# 2. Build the Extension
echo -e "${BLUE}Building Gtk4Tcl...${NC}"
make clean
make all

# 3. Generate Documentation
echo -e "${BLUE}Generating documentation...${NC}"
make docs

# 4. Installation
echo -e "${BLUE}Installation Settings${NC}"
DEFAULT_PREFIX="/usr/local"
read -p "Enter installation prefix [$DEFAULT_PREFIX]: " PREFIX
PREFIX=${PREFIX:-$DEFAULT_PREFIX}

# Calculate install directory (matching Makefile logic)
PACKAGE_NAME="Gtk4Tcl"
VERSION="0.9.0"
INSTALL_DIR="$PREFIX/lib/tcltk/$PACKAGE_NAME$VERSION"

echo "The extension will be installed to: $INSTALL_DIR"
read -p "Proceed with installation? (y/N) " proceed_resp
if [[ ! "$proceed_resp" =~ ^[Yy]$ ]]; then
    echo "Installation cancelled."
    exit 0
fi

# Try installing, use sudo if needed
if [ -w "$PREFIX/lib" ]; then
    make install PREFIX="$PREFIX"
else
    echo -e "${BLUE}Root privileges required for installation. Running with sudo...${NC}"
    sudo make install PREFIX="$PREFIX"
fi

echo "--------------------------------"
echo -e "${GREEN}Gtk4Tcl $VERSION installed successfully!${NC}"
echo ""
echo "To use Gtk4Tcl in your scripts:"
echo "  package require Gtk4Tcl"
echo ""
echo "Documentation is available at: $INSTALL_DIR/docs/ (if copied manually) or in the project directory."
echo "Note: To enable window positioning on Wayland, remember to set:"
echo "  export GDK_BACKEND=x11"
echo "--------------------------------"
