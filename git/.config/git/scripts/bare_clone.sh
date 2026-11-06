#!/usr/bin/env bash
# Usage: git bare_clone <url> [dir]
set -euo pipefail

url=${1:?usage: git bare_clone <url> [dir]}
dir=${2:-$(basename "$url" .git).git}

git clone --bare "$url" "$dir"
cd "$dir"

# `clone --bare` sets no fetch refspec, so `git fetch` never creates origin/* refs.
git config remote.origin.fetch "+refs/heads/*:refs/remotes/origin/*"
git fetch origin
