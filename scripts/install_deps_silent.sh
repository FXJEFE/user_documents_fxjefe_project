#!/usr/bin/env bash
# Silent install of LLVM, Ollama, Hugging Face tools, Python 3.11, OpenSSH server.
# Safe to re-run. Supports Debian/Ubuntu, RHEL/Fedora, macOS (Homebrew).
set -euo pipefail

echo "=== Silent dependency install ==="

install_debian() {
  export DEBIAN_FRONTEND=noninteractive
  sudo apt-get update -qq
  sudo apt-get install -y -qq llvm python3.11 python3.11-venv python3-pip openssh-server curl ca-certificates || true
  # Ollama
  if ! command -v ollama >/dev/null 2>&1; then
    curl -fsSL https://ollama.com/install.sh | sh || true
  fi
  # Hugging Face
  python3.11 -m pip install -q --upgrade pip || true
  python3.11 -m pip install -q huggingface_hub transformers || true
  # Enable SSH
  sudo systemctl enable --now ssh || sudo systemctl enable --now sshd || true
}

install_rhel() {
  sudo dnf install -y llvm python3.11 python3-pip openssh-server curl || sudo yum install -y llvm python3.11 python3-pip openssh-server curl || true
  if ! command -v ollama >/dev/null 2>&1; then
    curl -fsSL https://ollama.com/install.sh | sh || true
  fi
  python3.11 -m pip install -q --upgrade pip huggingface_hub transformers || true
  sudo systemctl enable --now sshd || true
}

install_macos() {
  if ! command -v brew >/dev/null 2>&1; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || true
  fi
  brew install llvm python@3.11 ollama || true
  brew services start ollama || true
  python3.11 -m pip install -q --upgrade pip huggingface_hub transformers || true
  # macOS SSH is usually already available; enable Remote Login if possible
  sudo systemsetup -setremotelogin on 2>/dev/null || true
}

if [[ "$(uname)" == "Darwin" ]]; then
  install_macos
elif command -v apt-get >/dev/null 2>&1; then
  install_debian
elif command -v dnf >/dev/null 2>&1 || command -v yum >/dev/null 2>&1; then
  install_rhel
else
  echo "Unsupported OS for silent install. Install manually: LLVM, Python 3.11, OpenSSH server, Ollama, huggingface_hub."
fi

echo "=== Dependency install finished ==="
echo "SSH: systemctl status ssh || systemctl status sshd"
echo "Ollama: ollama --version"
echo "Python: python3.11 --version"
