#!/bin/bash
set -euo pipefail

PW=$(kubectl -n gitlab get secret gitlab-root -o jsonpath='{.data.password}' | base64 -d)
REPO=tat-nguy-bonus
URL="http://root:${PW}@localhost:8181/root/${REPO}.git"
WORK=/tmp/${REPO}

# Skip if the repo already exists in GitLab (re-provision safe)
if git ls-remote "$URL" >/dev/null 2>&1; then
  echo "GitLab repo ${REPO} already exists, skipping push"
  exit 0
fi

rm -rf "$WORK" && mkdir -p "$WORK"
cp -r /vagrant/confs/app/. "$WORK/"
cd "$WORK"

git init -q -b main
git add .
git -c user.name="tat-nguy" -c user.email="tat-nguy@localhost" \
    commit -q -m "playground v1"
git push -q "$URL" main          # push-to-create: GitLab creates the project

echo "Pushed to http://localhost:8181/root/${REPO}"