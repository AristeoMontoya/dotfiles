#!/usr/bin/env bash
# Usage: git worktree-remote <branch> [path]
# path is relative to the directory the command was run from, and defaults to the
# branch name with "/" replaced by "-".
set -euo pipefail

branch=${1:?usage: git worktree-remote <branch> [path]}
path=${2:-${branch//\//-}}

# Git runs aliases from the repo toplevel; GIT_PREFIX is the directory the user was in.
cd "${GIT_PREFIX:-.}"

# Explicit refspec so this also works on bare clones that lack the configured one.
git fetch --prune origin '+refs/heads/*:refs/remotes/origin/*'

# Fast-forward the default branch's worktree, if it's checked out somewhere.
default=$(git symbolic-ref --short -q refs/remotes/origin/HEAD || true)
default=${default#origin/}

if [ -z "$default" ]; then
    default=$(git symbolic-ref --short HEAD)
fi

default_wt=$(git worktree list --porcelain | awk -v b="refs/heads/$default" '
    $1 == "worktree" { path = substr($0, 10) }
    $1 == "branch" && $2 == b { print path; exit }')

if [ -n "$default_wt" ]; then
    # Already fetched above; merging avoids needing an upstream configured on the branch.
    git -C "$default_wt" merge --ff-only "origin/$default"
fi

if git show-ref --verify --quiet "refs/heads/$branch"; then
    git worktree add "$path" "$branch"
else
    git worktree add --track -b "$branch" "$path" "origin/$branch"
fi
