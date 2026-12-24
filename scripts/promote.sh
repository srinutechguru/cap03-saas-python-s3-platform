#!/usr/bin/env bash
set -euo pipefail

ENV="${1:-}"
TAG="${2:-}"

if [[ -z "${ENV}" || -z "${TAG}" ]]; then
  echo "Usage: ./scripts/promote.sh <dev|qa|perf|uat|pre-prod|prod> <image-tag>"
  exit 1
fi

echo "[PROMOTE] Updating k8s/overlays/${ENV} to tag ${TAG}..."
cd "k8s/overlays/${ENV}"
kustomize edit set image "srinutechguru/cap03-s3-platform=srinutechguru/cap03-s3-platform:${TAG}"
echo "[OK] Updated k8s/overlays/${ENV}/kustomization.yaml"
