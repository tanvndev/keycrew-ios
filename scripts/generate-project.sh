#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${ROOT_DIR}"

XCODEGEN_VERSION="2.49.1"
XCODEGEN_SHA256="85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b"
INSTALL_IF_MISSING="false"

for arg in "$@"; do
  case "${arg}" in
    --install-if-missing)
      INSTALL_IF_MISSING="true"
      ;;
    *)
      echo "Lỗi: tham số không hợp lệ: ${arg}" >&2
      exit 2
      ;;
  esac
done

if ! command -v xcodegen >/dev/null 2>&1; then
  if [[ "${INSTALL_IF_MISSING}" != "true" ]]; then
    echo "Lỗi: chưa cài xcodegen. Cài XcodeGen ${XCODEGEN_VERSION} hoặc chạy với --install-if-missing trên macOS." >&2
    exit 1
  fi
  if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Lỗi: --install-if-missing chỉ hỗ trợ macOS runner." >&2
    exit 1
  fi
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "${TMP_DIR}"' EXIT
  ARCHIVE="${TMP_DIR}/xcodegen.zip"
  URL="https://github.com/yonaskolb/XcodeGen/releases/download/${XCODEGEN_VERSION}/xcodegen.zip"
  echo "Đang tải XcodeGen ${XCODEGEN_VERSION}..."
  curl -fsSL "${URL}" -o "${ARCHIVE}"
  ACTUAL_SHA="$(shasum -a 256 "${ARCHIVE}" | awk '{print $1}')"
  if [[ "${ACTUAL_SHA}" != "${XCODEGEN_SHA256}" ]]; then
    echo "Lỗi: checksum XcodeGen không khớp (expected ${XCODEGEN_SHA256}, got ${ACTUAL_SHA})." >&2
    exit 1
  fi
  unzip -q "${ARCHIVE}" -d "${TMP_DIR}/out"
  mkdir -p "${HOME}/.local/bin"
  cp "${TMP_DIR}/out/xcodegen/bin/xcodegen" "${HOME}/.local/bin/xcodegen"
  chmod +x "${HOME}/.local/bin/xcodegen"
  if [[ -d "${TMP_DIR}/out/xcodegen/share" ]]; then
    rm -rf "${HOME}/.local/share"
    mkdir -p "${HOME}/.local"
    cp -R "${TMP_DIR}/out/xcodegen/share" "${HOME}/.local/share"
  fi
  export PATH="${HOME}/.local/bin:${PATH}"
  if [[ -n "${GITHUB_PATH:-}" ]]; then
    echo "${HOME}/.local/bin" >> "${GITHUB_PATH}"
  fi
fi

echo "XcodeGen version: $(xcodegen --version)"
xcodegen generate --spec "${ROOT_DIR}/project.yml" --project "${ROOT_DIR}"

SCHEME_PATH="${ROOT_DIR}/KeyCrew.xcodeproj/xcshareddata/xcschemes/KeyCrew.xcscheme"
if [[ ! -f "${SCHEME_PATH}" ]]; then
  echo "Lỗi: không tìm thấy shared scheme tại ${SCHEME_PATH}" >&2
  exit 1
fi

echo "Đã sinh project và shared scheme KeyCrew thành công."
