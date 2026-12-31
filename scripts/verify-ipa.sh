#!/usr/bin/env bash
set -euo pipefail

# Kiểm tra toàn diện IPA cho cả chế độ unsigned và ad_hoc.
# Dùng được trên macOS CI (đầy đủ Mach-O + codesign) và kiểm tra cấu trúc ZIP/plist trên Linux.

IPA_PATH="${1:-}"
SIGNING_MODE="${2:-unsigned}"
EXPECTED_APP_BUNDLE_ID="${3:-com.example.keycrew}"

if [[ -z "${IPA_PATH}" || ! -f "${IPA_PATH}" ]]; then
  echo "Lỗi: không tìm thấy file IPA: ${IPA_PATH}" >&2
  exit 1
fi

if [[ "${SIGNING_MODE}" != "unsigned" && "${SIGNING_MODE}" != "ad_hoc" ]]; then
  echo "Lỗi: signing_mode không hợp lệ: ${SIGNING_MODE}" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "== Kiểm tra ZIP hợp lệ =="
unzip -tq "${IPA_PATH}"

echo "== Giải nén để kiểm tra cấu trúc =="
unzip -q "${IPA_PATH}" -d "${TMP_DIR}/extracted"

APP_PATH="${TMP_DIR}/extracted/Payload/KeyCrew.app"
APPEX_PATH="${APP_PATH}/PlugIns/KeyCrewKeyboard.appex"
APP_PLIST="${APP_PATH}/Info.plist"
APPEX_PLIST="${APPEX_PATH}/Info.plist"

[[ -f "${APP_PLIST}" ]] || { echo "Lỗi: thiếu Payload/KeyCrew.app/Info.plist" >&2; exit 1; }
[[ -f "${APPEX_PLIST}" ]] || { echo "Lỗi: thiếu Payload/KeyCrew.app/PlugIns/KeyCrewKeyboard.appex/Info.plist" >&2; exit 1; }

echo "== Kiểm tra không chứa file chứng chỉ, khóa riêng hoặc cấu hình ký tạm =="
FORBIDDEN_HITS="$(find "${TMP_DIR}/extracted" -type f \( \
  -name '*.p12' -o -name '*.cer' -o -name '*.key' -o -name '*.pem' -o -name 'ExportOptions.plist' \
\) -print)"
if [[ -n "${FORBIDDEN_HITS}" ]]; then
  echo "Lỗi: phát hiện file nhạy cảm/tạm không được phép trong IPA:" >&2
  echo "${FORBIDDEN_HITS}" >&2
  exit 1
fi

# Kiểm tra không có .mobileprovision lạc ở ngoài vị trí embedded.mobileprovision.
ALL_PROFILES="$(find "${TMP_DIR}/extracted" -type f -name '*.mobileprovision' -print)"
if [[ "${SIGNING_MODE}" == "unsigned" && -n "${ALL_PROFILES}" ]]; then
  echo "Lỗi: IPA unsigned không nên chứa file .mobileprovision." >&2
  exit 1
fi
if [[ "${SIGNING_MODE}" == "ad_hoc" ]]; then
  while IFS= read -r prof; do
    [[ -z "${prof}" ]] && continue
    if [[ "${prof}" != "${APP_PATH}/embedded.mobileprovision" && "${prof}" != "${APPEX_PATH}/embedded.mobileprovision" ]]; then
      echo "Lỗi: phát hiện provisioning profile ngoài vị trí chuẩn: ${prof}" >&2
      exit 1
    fi
  done <<< "${ALL_PROFILES}"
  [[ -f "${APP_PATH}/embedded.mobileprovision" ]] || { echo "Lỗi: thiếu embedded.mobileprovision trong KeyCrew.app" >&2; exit 1; }
  [[ -f "${APPEX_PATH}/embedded.mobileprovision" ]] || { echo "Lỗi: thiếu embedded.mobileprovision trong KeyCrewKeyboard.appex" >&2; exit 1; }
fi

echo "== Kiểm tra metadata Info.plist của app và extension =="
read -r APP_EXEC APPEX_EXEC < <(python3 - "${APP_PLIST}" "${APPEX_PLIST}" "${EXPECTED_APP_BUNDLE_ID}" <<'PY'
import plistlib
import sys

app_plist_path, appex_plist_path, expected_app_id = sys.argv[1:4]
with open(app_plist_path, "rb") as f:
    app_info = plistlib.load(f)
with open(appex_plist_path, "rb") as f:
    appex_info = plistlib.load(f)

app_id = app_info.get("CFBundleIdentifier", "")
appex_id = appex_info.get("CFBundleIdentifier", "")
if app_id != expected_app_id:
    raise SystemExit(f"Lỗi: app CFBundleIdentifier là '{app_id}', mong đợi '{expected_app_id}'")
if not appex_id.startswith(expected_app_id + "."):
    raise SystemExit(f"Lỗi: extension CFBundleIdentifier '{appex_id}' không đúng tiền tố '{expected_app_id}.'")

ns_ext = appex_info.get("NSExtension")
if not isinstance(ns_ext, dict):
    raise SystemExit("Lỗi: thiếu NSExtension trong KeyCrewKeyboard/Info.plist")
if ns_ext.get("NSExtensionPointIdentifier") != "com.apple.keyboard-service":
    raise SystemExit(f"Lỗi: NSExtensionPointIdentifier sai: {ns_ext.get('NSExtensionPointIdentifier')}")

attrs = ns_ext.get("NSExtensionAttributes")
if not isinstance(attrs, dict):
    raise SystemExit("Lỗi: thiếu NSExtensionAttributes trong KeyCrewKeyboard/Info.plist")
req_open_access = attrs.get("RequestsOpenAccess")
if not isinstance(req_open_access, bool):
    raise SystemExit(f"Lỗi: RequestsOpenAccess phải là kiểu boolean, thực tế: {req_open_access!r}")

app_exec = app_info.get("CFBundleExecutable", "")
appex_exec = appex_info.get("CFBundleExecutable", "")
if not app_exec or not appex_exec:
    raise SystemExit("Lỗi: thiếu CFBundleExecutable")
print(f"{app_exec} {appex_exec}")
PY
)

APP_BIN="${APP_PATH}/${APP_EXEC}"
APPEX_BIN="${APPEX_PATH}/${APPEX_EXEC}"
[[ -f "${APP_BIN}" ]] || { echo "Lỗi: thiếu executable của app: ${APP_BIN}" >&2; exit 1; }
[[ -f "${APPEX_BIN}" ]] || { echo "Lỗi: thiếu executable của extension: ${APPEX_BIN}" >&2; exit 1; }

if [[ "$(uname -s)" == "Darwin" ]]; then
  echo "== Kiểm tra nền tảng iOS device & kiến trúc arm64 =="
  for BIN in "${APP_BIN}" "${APPEX_BIN}"; do
    ARCHS="$(lipo -archs "${BIN}")"
    echo "Binary $(basename "${BIN}") archs: ${ARCHS}"
    if [[ " ${ARCHS} " != *" arm64 "* ]]; then
      echo "Lỗi: $(basename "${BIN}") không chứa kiến trúc arm64." >&2
      exit 1
    fi
    PLATFORM_OUT="$(xcrun vtool -show-build "${BIN}")"
    if echo "${PLATFORM_OUT}" | grep -q "IOSSIMULATOR"; then
      echo "Lỗi: $(basename "${BIN}") là binary iOS Simulator, không hợp lệ cho IPA thiết bị thật!" >&2
      exit 1
    fi
    if ! echo "${PLATFORM_OUT}" | grep -Eq "platform[[:space:]]+(IOS|2)([[:space:]]|$)"; then
      echo "Lỗi: $(basename "${BIN}") không phải nền tảng iOS device." >&2
      echo "${PLATFORM_OUT}" >&2
      exit 1
    fi
  done

  if [[ "${SIGNING_MODE}" == "ad_hoc" ]]; then
    echo "== Kiểm tra chữ ký codesign (app và extension) =="
    codesign --verify --deep --strict --verbose=2 "${APP_PATH}"
    codesign --verify --strict --verbose=2 "${APPEX_PATH}"

    APP_SIGN_TEAM="$(codesign -dvvv "${APP_PATH}" 2>&1 | awk -F= '/^TeamIdentifier=/{print $2}')"
    APPEX_SIGN_TEAM="$(codesign -dvvv "${APPEX_PATH}" 2>&1 | awk -F= '/^TeamIdentifier=/{print $2}')"
    if [[ -z "${APP_SIGN_TEAM}" || "${APP_SIGN_TEAM}" != "${APPEX_SIGN_TEAM}" ]]; then
      echo "Lỗi: TeamIdentifier của app và extension không khớp." >&2
      exit 1
    fi
    echo "Chữ ký hợp lệ cho cả KeyCrew.app và KeyCrewKeyboard.appex."
  fi
else
  echo "Lưu ý: đang chạy trên Linux — bỏ qua kiểm tra Mach-O (lipo/vtool) và codesign (sẽ chạy trên macOS CI)."
fi

SHA_OUT="${IPA_PATH}.sha256"
if command -v sha256sum >/dev/null 2>&1; then
  (cd "$(dirname "${IPA_PATH}")" && sha256sum "$(basename "${IPA_PATH}")") > "${SHA_OUT}"
else
  (cd "$(dirname "${IPA_PATH}")" && shasum -a 256 "$(basename "${IPA_PATH}")") > "${SHA_OUT}"
fi
echo "SHA-256: $(cat "${SHA_OUT}")"
echo "Xác minh IPA hoàn tất thành công."
