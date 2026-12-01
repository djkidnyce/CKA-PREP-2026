#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Download CRI Dockerd Debian package directly into the Question-9 directory
wget https://github.com/Mirantis/cri-dockerd/releases/download/v0.3.20/cri-dockerd_0.3.20.3-0.debian-bullseye_amd64.deb -O "$SCRIPT_DIR/cri-dockerd.deb"

echo "CRI Dockerd package downloaded to $SCRIPT_DIR/cri-dockerd.deb"
