#!/usr/bin/env bash
# Prepare a workstation for the Minikube instructions in the README.
set -euo pipefail

tools=(curl docker minikube kubectl)
has() { command -v "$1" >/dev/null 2>&1; }

check() {
  local tool failed=0
  for tool in "${tools[@]}"; do
    if ! has "$tool"; then
      echo "Missing: $tool" >&2
      failed=1
    fi
  done
  if has docker && ! docker info >/dev/null 2>&1; then
    echo "Docker is installed. Start the engine and check that 'docker info' works in this terminal." >&2
    failed=1
  fi
  if (( failed == 0 )); then
    curl --version >/dev/null && minikube version && kubectl version --client || return 1
    echo "Ready for the Grace Minikube setup."
  fi
  return "$failed"
}

if [[ $# == 1 && $1 == --check ]]; then
  check
  exit
elif (( $# != 0 )); then
  echo "Usage: bash install-prerequisites.sh [--check]" >&2
  exit 2
fi

if [[ $(uname -s) == Darwin ]]; then
  # A new terminal may not have loaded Homebrew's PATH yet.
  for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if ! has brew && [[ -x $brew_bin ]]; then eval "$("$brew_bin" shellenv)"; fi
  done
fi

missing=()
for tool in "${tools[@]}"; do
  if ! has "$tool"; then missing+=("$tool"); fi
done
if (( ${#missing[@]} == 0 )); then
  check
  exit
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
case "$(uname -s)" in
  Darwin)
    if ! has brew; then
      /usr/bin/curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$tmp/install-brew.sh"
      /bin/bash "$tmp/install-brew.sh"
      if [[ $(uname -m) == arm64 ]]; then brew_bin=/opt/homebrew/bin/brew; else brew_bin=/usr/local/bin/brew; fi
      eval "$("$brew_bin" shellenv)"
      echo "For future terminals, follow Homebrew's printed shellenv instructions."
    fi
    for tool in "${missing[@]}"; do
      if has "$tool"; then continue; fi
      case "$tool" in
        docker)
          if [[ ! -d /Applications/Docker.app ]]; then brew install --cask docker-desktop; fi
          echo "Open Docker Desktop and finish its initial setup."
          ;;
        kubectl) brew install kubernetes-cli ;;
        *) brew install "$tool" ;;
      esac
    done
    ;;
  Linux)
    case "$(uname -m)" in
      x86_64) arch=amd64 ;;
      aarch64|arm64) arch=arm64 ;;
      *) echo "This installer supports Linux amd64 and arm64." >&2; exit 1 ;;
    esac
    if ! has apt-get; then
      echo "Automatic installation requires Ubuntu or Debian. Install the missing tools with your distribution's package manager: ${missing[*]}" >&2
      exit 1
    fi
    admin=()
    if (( EUID != 0 )); then admin=(sudo); fi
    packages=()
    if ! has curl; then packages+=(curl); fi
    if ! has docker; then packages+=(docker.io); fi
    if (( ${#packages[@]} )); then
      "${admin[@]}" apt-get update
      "${admin[@]}" apt-get install -y ca-certificates "${packages[@]}"
    fi
    if ! has minikube; then
      curl -fsSL "https://storage.googleapis.com/minikube/releases/latest/minikube-linux-$arch" -o "$tmp/minikube"
      "${admin[@]}" install -D -m 0755 "$tmp/minikube" /usr/local/bin/minikube
    fi
    if ! has kubectl; then
      version=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
      [[ $version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Unexpected Kubernetes release: $version" >&2; exit 1; }
      curl -fsSL "https://dl.k8s.io/release/$version/bin/linux/$arch/kubectl" -o "$tmp/kubectl"
      "${admin[@]}" install -D -m 0755 "$tmp/kubectl" /usr/local/bin/kubectl
    fi
    ;;
  *) echo "Run this script on macOS or Linux (Ubuntu or Debian)." >&2; exit 1 ;;
esac

check
