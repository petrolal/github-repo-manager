#!/usr/bin/env bash
# Resolve the release version for the current workflow run.
#
# Reads:
#   INPUT_VERSION     optional version provided via workflow_dispatch
#   GITHUB_REF        git ref of the triggering event
#   GITHUB_REF_NAME   tag name when triggered by a tag push
#   FALLBACK_VERSION  version to use for non-tag runs (default: 0.1.0)
#
# Writes VERSION, TAG_NAME and CI_VERSION to GITHUB_OUTPUT, and CI_VERSION to
# GITHUB_ENV so build tools (e.g. sbt) can pick it up directly.
set -euo pipefail

INPUT_VERSION="${INPUT_VERSION:-}"
FALLBACK_VERSION="${FALLBACK_VERSION:-0.1.0}"

if [ -n "$INPUT_VERSION" ]; then
  VERSION="${INPUT_VERSION#v}"
elif [[ "${GITHUB_REF:-}" == refs/tags/* ]]; then
  VERSION="${GITHUB_REF_NAME#v}"
else
  VERSION="$FALLBACK_VERSION"
fi

TAG_NAME="v${VERSION}"

: "${GITHUB_OUTPUT:?GITHUB_OUTPUT is not set}"
: "${GITHUB_ENV:?GITHUB_ENV is not set}"

{
  echo "VERSION=${VERSION}"
  echo "TAG_NAME=${TAG_NAME}"
  echo "CI_VERSION=${VERSION}"
} >> "$GITHUB_OUTPUT"

echo "CI_VERSION=${VERSION}" >> "$GITHUB_ENV"
echo "Resolved version: ${VERSION} (tag: ${TAG_NAME})"
