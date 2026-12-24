#!/usr/bin/env bash
set -euo pipefail

TAG="${1:-v1.0.0}"
CLUSTER="${KIND_CLUSTER:-cka}"
IMAGE="srinutechguru/cap03-s3-platform:${TAG}"

echo "[1/2] Building Docker image ${IMAGE}..."
docker build -t "${IMAGE}" -t "srinutechguru/cap03-s3-platform:latest" ./app

echo "[2/2] Loading image into KinD cluster '${CLUSTER}'..."
kind load docker-image "${IMAGE}" --name "${CLUSTER}"
kind load docker-image "srinutechguru/cap03-s3-platform:latest" --name "${CLUSTER}"

echo "[OK] Built and loaded ${IMAGE} into KinD cluster '${CLUSTER}'."
