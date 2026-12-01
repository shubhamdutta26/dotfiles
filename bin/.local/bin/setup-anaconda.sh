#!/usr/bin/env bash
set -euo pipefail

INSTALLER="Anaconda3-2025.06-0-Linux-x86_64.sh"
URL="https://repo.anaconda.com/archive/$INSTALLER"
INSTALL_DIR="$HOME/anaconda3"
CONDA="$INSTALL_DIR/bin/conda"

# Download and install Anaconda
if [[ ! -x "$CONDA" ]]; then
    echo "Downloading Anaconda..."

    TMP_DIR=$(mktemp -d)
    trap 'rm -rf "$TMP_DIR"' EXIT

    curl -fL --retry 3 "$URL" -o "$TMP_DIR/$INSTALLER"

    echo "Installing Anaconda..."
    bash "$TMP_DIR/$INSTALLER" -b -p "$INSTALL_DIR"
else
    echo "Anaconda is already installed. Skipping installation."
fi

# Accept Anaconda repository Terms of Service
"$CONDA" tos accept

# Initialize Conda for Bash
"$CONDA" init bash

# Disable automatic activation of the base environment
"$CONDA" config --set auto_activate_base false

# Update Conda
echo "Updating Conda..."
"$CONDA" update -n base -c defaults conda -y

# Update Anaconda Navigator
echo "Updating Anaconda Navigator..."
"$CONDA" update -n base anaconda-navigator -y

# Verify installation
"$CONDA" --version

echo "Anaconda setup completed successfully."
echo "Restart your terminal to start using Conda."

