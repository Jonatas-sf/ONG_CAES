#!/usr/bin/env bash
# setup-github-repo.sh
# Usage: chmod +x setup-github-repo.sh && ./setup-github-repo.sh
# This script assumes you run it at the root of the project directory (where your site files are).
# It will initialize git (if needed), create semantic commits, create branches (main, develop),
# optionally create the remote GitHub repo via `gh` CLI (if installed & authenticated) and push branches.
# Config: change USER and REPO variables below if needed.

set -euo pipefail

USER="Jonatas-sf"
REPO="ONG_CAES"
REMOTE="https://github.com/${USER}/${REPO}.git"

echo "Running GitHub setup script for ${USER}/${REPO}"
echo

# Check git
if ! command -v git >/dev/null 2>&1; then
  echo "ERROR: git is not installed. Install git and re-run."
  exit 1
fi

# If there's no .git, initialize and make initial commit(s)
if [ ! -d .git ]; then
  echo "Initializing git repository..."
  git init
  git add .
  git commit -m "chore: inicializa repositório com site (base enviado pelo usuário)"
else
  echo "Existing git repository detected."
  echo "Staging and committing any unstaged changes..."
  git add .
  # If there are changes to commit, create commit; otherwise skip
  if ! git diff --cached --quiet; then
    git commit -m "chore: atualiza código - ajustes antes de push para GitHub"
  else
    echo "Nothing to commit."
  fi
fi

# Create main branch if not exists, then create develop branch
echo "Creating branches (main, develop) following GitFlow..."
git checkout -B main
if git show-ref --verify --quiet refs/heads/develop; then
  echo "Branch 'develop' already exists."
else
  git checkout -b develop
  git commit --allow-empty -m "chore: branch develop inicial (gitflow)"
fi

# If gh CLI is available, attempt to create the repo and set remote automatically
if command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI 'gh' found. Attempting to create repository ${USER}/${REPO} (public)..."
  # If repo already exists this will return non-zero; use --confirm to skip interactive prompts
  if gh repo view "${USER}/${REPO}" >/dev/null 2>&1; then
    echo "Repository ${USER}/${REPO} already exists on GitHub."
    git remote remove origin 2>/dev/null || true
    git remote add origin "${REMOTE}"
  else
    gh repo create "${USER}/${REPO}" --public --confirm --source=. --remote=origin
  fi

  # Push branches
  echo "Pushing branches to origin..."
  git push -u origin develop
  git checkout main
  git merge develop --no-ff -m "chore(release): merge develop → main"
  git push -u origin main
  # Tag release
  git tag -a v1.0.0 -m "v1.0.0 - release inicial"
  git push origin --tags
  echo "Repository created and initial branches pushed. GitHub Pages can be enabled in the repo Settings -> Pages."
else
  # gh not installed: print manual instructions
  echo "GitHub CLI 'gh' not found. Please create the repository manually or install gh (https://cli.github.com/)."
  echo "Manual steps:"
  echo "1) Go to https://github.com/new and create a repository named ${REPO} under ${USER} (Public or Private)."
  echo "2) Run the following commands locally:"
  echo "   git remote add origin ${REMOTE}"
  echo "   git push -u origin develop"
  echo "   git checkout main"
  echo "   git merge develop --no-ff -m "chore(release): merge develop → main""
  echo "   git push -u origin main"
  echo "   git tag -a v1.0.0 -m "v1.0.0 - release inicial""
  echo "   git push origin --tags"
fi

echo
echo "Done. Next suggestions:"
echo "- If using GitHub Pages: enable Pages from Settings -> Pages and point to branch 'main' (root) or 'gh-pages'."
echo "- Consider protecting 'main' (Settings -> Branches) to require PR reviews before merge."
echo "- Use 'feature/*' branches off develop for new work, open PRs to merge into develop."
