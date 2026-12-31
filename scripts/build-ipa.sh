#!/usr/bin/env bash
set -euo pipefail

# Build IPA cho KeyCrew trên macOS runner.
# Hỗ trợ 2 chế độ:
#   - unsigned: Release iphoneos arm64 không ký (dùng để ký lại sau)
#   - ad_hoc:   Release iphoneos arm64 ký bằng Apple Distribution .p12 + 2 profile Ad Hoc riêng

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${ROOT_DIR}"

SIGNING_MODE="${SIGNING_MODE:-unsigned}"
APP_BUNDLE_ID="${APP_BUNDLE_ID:-com.example.keycrew}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
OUTPUT_DIR="${OUTPUT_DIR:-${ROOT_DIR}/artifacts}"

if [[ "${SIGNING_MODE}" != "unsigned" && "${SIGNING_MODE}" != "ad_hoc" ]]; then
  echo "Lỗi: SIGNING_MODE phải là 'unsigned' hoặc 'ad_hoc' (hiện tại: '${SIGNING_MODE}')." >&2
  exit 1
fi

if ! [[ "${APP_BUNDLE_ID}" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]]; then
  echo "Lỗi: APP_BUNDLE_ID không hợp lệ: '${APP_BUNDLE_ID}'." >&2
  exit 1
fi

if ! [[ "${BUILD_NUMBER}" =~ ^[0-9]+$ ]] || [[ "${BUILD_NUMBER}" -lt 1 ]]; then
  echo "Lỗi: BUILD_NUMBER phải là số nguyên dương (hiện tại: '${BUILD_NUMBER}')." >&2
  exit 1
fi

KEYBOARD_BUNDLE_ID="${APP_BUNDLE_ID}.keyboard"
mkdir -p "${OUTPUT_DIR}"

echo "=== Cấu hình build KeyCrew ==="
echo "Signing mode:       ${SIGNING_MODE}"
echo "App Bundle ID:      ${APP_BUNDLE_ID}"
echo "Keyboard Bundle ID: ${KEYBOARD_BUNDLE_ID}"
echo "Build number:       ${BUILD_NUMBER}"
echo "Output dir:         ${OUTPUT_DIR}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Lỗi: script build IPA phải chạy trên macOS (GitHub Actions macOS runner)." >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
TEMP_KEYCHAIN=""
INSTALLED_PROFILES=()
ORIG_KEYCHAINS=""

cleanup() {
  local exit_code=$?
  set +e
  if [[ -n "${TEMP_KEYCHAIN}" ]]; then
    security delete-keychain "${TEMP_KEYCHAIN}" >/dev/null 2>&1 || true
    if [[ -n "${ORIG_KEYCHAINS}" ]]; then
      # shellcheck disable=SC2086
      security list-keychains -d user -s ${ORIG_KEYCHAINS} >/dev/null 2>&1 || true
    fi
  fi
  for prof in "${INSTALLED_PROFILES[@]:-}"; do
    if [[ -n "${prof}" && -f "${prof}" ]]; then
      rm -f "${prof}"
    fi
  done
  rm -rf "${WORK_DIR}"
  exit "${exit_code}"
}
trap cleanup EXIT

decode_base64_to_file() {
  local value="$1"
  local dest="$2"
  # Hỗ trợ cả chuỗi base64 một dòng hoặc nhiều dòng.
  printf '%s' "${value}" | tr -d '[:space:]' | base64 --decode > "${dest}"
}

inspect_profile() {
  local profile_path="$1"
  local expected_team="$2"
  local expected_bundle_id="$3"
  local label="$4"
  local decoded_plist="${WORK_DIR}/${label}.decoded.plist"

  security cms -D -i "${profile_path}" > "${decoded_plist}"

  python3 - "${decoded_plist}" "${expected_team}" "${expected_bundle_id}" "${label}" <<'PY'
import datetime
import plistlib
import sys

plist_path, expected_team, expected_bundle_id, label = sys.argv[1:5]
with open(plist_path, "rb") as f:
    data = plistlib.load(f)

uuid = data.get("UUID", "")
name = data.get("Name", "")
teams = data.get("TeamIdentifier") or []
if expected_team not in teams:
    raise SystemExit(f"Lỗi profile {label}: TeamIdentifier không khớp APPLE_TEAM_ID.")

entitlements = data.get("Entitlements") or {}
app_id = entitlements.get("application-identifier", "")
expected_app_id = f"{expected_team}.{expected_bundle_id}"
if app_id != expected_app_id:
    raise SystemExit(f"Lỗi profile {label}: application-identifier '{app_id}' không khớp '{expected_app_id}'.")

if data.get("ProvisionsAllDevices") is True:
    raise SystemExit(f"Lỗi profile {label}: đây là Enterprise/In-House profile, không phải Ad Hoc.")

devices = data.get("ProvisionedDevices")
if not isinstance(devices, list) or len(devices) == 0:
    raise SystemExit(f"Lỗi profile {label}: thiếu danh sách thiết bị (không phải Ad Hoc profile).")

get_task_allow = entitlements.get("get-task-allow")
if get_task_allow is not False:
    raise SystemExit(f"Lỗi profile {label}: get-task-allow phải là false đối với Ad Hoc (thực tế: {get_task_allow!r}).")

expiration = data.get("ExpirationDate")
if not isinstance(expiration, datetime.datetime):
    raise SystemExit(f"Lỗi profile {label}: thiếu ExpirationDate.")
now = datetime.datetime.now(datetime.timezone.utc)
exp_utc = expiration if expiration.tzinfo else expiration.replace(tzinfo=datetime.timezone.utc)
if exp_utc <= now:
    raise SystemExit(f"Lỗi profile {label}: profile đã hết hạn ({exp_utc.isoformat()}).")

# Không in danh sách UDID hay nội dung nhạy cảm của profile.
print(f"{uuid}\t{name}\t{exp_utc.date().isoformat()}\t{len(devices)}")
PY
}

if [[ "${SIGNING_MODE}" == "unsigned" ]]; then
  BUILD_PRODUCTS_DIR="${WORK_DIR}/products"
  mkdir -p "${BUILD_PRODUCTS_DIR}"

  echo "=== Build Release (iphoneos, unsigned) ==="
  xcodebuild build \
    -project "${ROOT_DIR}/KeyCrew.xcodeproj" \
    -scheme KeyCrew \
    -configuration Release \
    -sdk iphoneos \
    -destination 'generic/platform=iOS' \
    CONFIGURATION_BUILD_DIR="${BUILD_PRODUCTS_DIR}" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY="" \
    DEVELOPMENT_TEAM="" \
    KEYCREW_APP_BUNDLE_ID="${APP_BUNDLE_ID}" \
    KEYCREW_KEYBOARD_BUNDLE_ID="${KEYBOARD_BUNDLE_ID}" \
    CURRENT_PROJECT_VERSION="${BUILD_NUMBER}"

  APP_BUNDLE="${BUILD_PRODUCTS_DIR}/KeyCrew.app"
  APPEX_BUNDLE="${APP_BUNDLE}/PlugIns/KeyCrewKeyboard.appex"
  [[ -d "${APP_BUNDLE}" ]] || { echo "Lỗi: không tìm thấy KeyCrew.app sau khi build." >&2; exit 1; }
  [[ -d "${APPEX_BUNDLE}" ]] || { echo "Lỗi: không tìm thấy PlugIns/KeyCrewKeyboard.appex trong KeyCrew.app." >&2; exit 1; }

  echo "=== Đóng gói KeyCrew-unsigned.ipa ==="
  PAYLOAD_ROOT="${WORK_DIR}/ipa_stage"
  mkdir -p "${PAYLOAD_ROOT}/Payload"
  ditto "${APP_BUNDLE}" "${PAYLOAD_ROOT}/Payload/KeyCrew.app"

  IPA_OUT="${OUTPUT_DIR}/KeyCrew-unsigned.ipa"
  rm -f "${IPA_OUT}" "${IPA_OUT}.sha256"
  (cd "${PAYLOAD_ROOT}" && zip -qry "${IPA_OUT}" Payload)

  echo "Lưu ý: Đây là IPA CHƯA KÝ (unsigned), không thể cài trực tiếp lên iPhone."
  bash "${SCRIPT_DIR}/verify-ipa.sh" "${IPA_OUT}" unsigned "${APP_BUNDLE_ID}"
  exit 0
fi

# === Chế độ ad_hoc ===
REQUIRED_SECRETS=(
  APPLE_TEAM_ID
  BUILD_CERTIFICATE_BASE64
  P12_PASSWORD
  APP_PROFILE_BASE64
  KEYBOARD_PROFILE_BASE64
  KEYCHAIN_PASSWORD
)
MISSING=()
for var_name in "${REQUIRED_SECRETS[@]}"; do
  if [[ -z "${!var_name:-}" ]]; then
    MISSING+=("${var_name}")
  fi
done
if [[ "${#MISSING[@]}" -gt 0 ]]; then
  echo "Lỗi: thiếu GitHub Secrets bắt buộc cho chế độ ad_hoc: ${MISSING[*]}" >&2
  echo "Không in giá trị secrets. Vui lòng cấu hình đầy đủ hoặc chọn signing_mode=unsigned." >&2
  exit 1
fi

P12_PATH="${WORK_DIR}/dist.p12"
APP_PROFILE_PATH="${WORK_DIR}/app.mobileprovision"
KEYBOARD_PROFILE_PATH="${WORK_DIR}/keyboard.mobileprovision"
decode_base64_to_file "${BUILD_CERTIFICATE_BASE64}" "${P12_PATH}"
decode_base64_to_file "${APP_PROFILE_BASE64}" "${APP_PROFILE_PATH}"
decode_base64_to_file "${KEYBOARD_PROFILE_BASE64}" "${KEYBOARD_PROFILE_PATH}"

echo "=== Kiểm tra metadata provisioning profile (ẩn UDID & dữ liệu nhạy cảm) ==="
IFS=$'\t' read -r APP_PROFILE_UUID APP_PROFILE_NAME APP_PROFILE_EXP APP_DEVICE_COUNT < <(
  inspect_profile "${APP_PROFILE_PATH}" "${APPLE_TEAM_ID}" "${APP_BUNDLE_ID}" "app"
)
echo "Profile app hợp lệ: uuid=${APP_PROFILE_UUID}, expires=${APP_PROFILE_EXP}, devices=${APP_DEVICE_COUNT}"

IFS=$'\t' read -r KB_PROFILE_UUID KB_PROFILE_NAME KB_PROFILE_EXP KB_DEVICE_COUNT < <(
  inspect_profile "${KEYBOARD_PROFILE_PATH}" "${APPLE_TEAM_ID}" "${KEYBOARD_BUNDLE_ID}" "keyboard"
)
echo "Profile keyboard hợp lệ: uuid=${KB_PROFILE_UUID}, expires=${KB_PROFILE_EXP}, devices=${KB_DEVICE_COUNT}"

# Tạo keychain tạm để ký, không đụng keychain hệ thống.
ORIG_KEYCHAINS="$(security list-keychains -d user | tr -d '"' | tr '\n' ' ')"
TEMP_KEYCHAIN="${WORK_DIR}/keycrew-signing.keychain-db"
security create-keychain -p "${KEYCHAIN_PASSWORD}" "${TEMP_KEYCHAIN}"
security set-keychain-settings -lut 21600 "${TEMP_KEYCHAIN}"
security unlock-keychain -p "${KEYCHAIN_PASSWORD}" "${TEMP_KEYCHAIN}"

# shellcheck disable=SC2086
security list-keychains -d user -s "${TEMP_KEYCHAIN}" ${ORIG_KEYCHAINS}
security import "${P12_PATH}" \
  -k "${TEMP_KEYCHAIN}" \
  -P "${P12_PASSWORD}" \
  -T /usr/bin/codesign \
  -T /usr/bin/security \
  -f pkcs12 >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "${KEYCHAIN_PASSWORD}" "${TEMP_KEYCHAIN}" >/dev/null

# Xác minh chứng chỉ Distribution có trong keychain tạm.
CERT_LINE="$(security find-identity -v -p codesigning "${TEMP_KEYCHAIN}" | grep -E "Apple Distribution|iPhone Distribution" | head -n 1 || true)"
if [[ -z "${CERT_LINE}" ]]; then
  echo "Lỗi: không tìm thấy chứng chỉ Apple Distribution / iPhone Distribution hợp lệ trong file .p12." >&2
  exit 1
fi
CERT_SHA1="$(echo "${CERT_LINE}" | awk '{print $2}')"
echo "Đã xác minh chứng chỉ Distribution (SHA-1 prefix: ${CERT_SHA1:0:8}...)."

# Cài 2 provisioning profile vào thư mục chuẩn theo UUID.
PROFILES_DIR="${HOME}/Library/MobileDevice/Provisioning Profiles"
mkdir -p "${PROFILES_DIR}"
APP_PROFILE_DEST="${PROFILES_DIR}/${APP_PROFILE_UUID}.mobileprovision"
KB_PROFILE_DEST="${PROFILES_DIR}/${KB_PROFILE_UUID}.mobileprovision"
cp "${APP_PROFILE_PATH}" "${APP_PROFILE_DEST}"
cp "${KEYBOARD_PROFILE_PATH}" "${KB_PROFILE_DEST}"
INSTALLED_PROFILES=("${APP_PROFILE_DEST}" "${KB_PROFILE_DEST}")

ARCHIVE_PATH="${WORK_DIR}/KeyCrew.xcarchive"
EXPORT_PATH="${WORK_DIR}/export"
EXPORT_OPTIONS="${WORK_DIR}/ExportOptions.plist"
mkdir -p "${EXPORT_PATH}"

echo "=== Archive Release (iphoneos, Ad Hoc) ==="
xcodebuild archive \
  -project "${ROOT_DIR}/KeyCrew.xcodeproj" \
  -scheme KeyCrew \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -archivePath "${ARCHIVE_PATH}" \
  CODE_SIGN_STYLE=Manual \
  DEVELOPMENT_TEAM="${APPLE_TEAM_ID}" \
  CODE_SIGN_IDENTITY="${CERT_SHA1}" \
  KEYCREW_APP_BUNDLE_ID="${APP_BUNDLE_ID}" \
  KEYCREW_KEYBOARD_BUNDLE_ID="${KEYBOARD_BUNDLE_ID}" \
  KEYCREW_APP_PROFILE_SPECIFIER="${APP_PROFILE_UUID}" \
  KEYCREW_KEYBOARD_PROFILE_SPECIFIER="${KB_PROFILE_UUID}" \
  CURRENT_PROJECT_VERSION="${BUILD_NUMBER}"

echo "=== Tạo ExportOptions.plist (method: release-testing) ==="
python3 - "${EXPORT_OPTIONS}" "${APPLE_TEAM_ID}" "${APP_BUNDLE_ID}" "${APP_PROFILE_UUID}" "${KEYBOARD_BUNDLE_ID}" "${KB_PROFILE_UUID}" <<'PY'
import plistlib
import sys

out_path, team_id, app_id, app_uuid, kb_id, kb_uuid = sys.argv[1:7]
options = {
    "method": "release-testing",
    "teamID": team_id,
    "signingStyle": "manual",
    "signingCertificate": "Apple Distribution",
    "stripSwiftSymbols": True,
    "provisioningProfiles": {
        app_id: app_uuid,
        kb_id: kb_uuid,
    },
}
with open(out_path, "wb") as f:
    plistlib.dump(options, f)
PY

echo "=== Xuất IPA Ad Hoc ==="
xcodebuild -exportArchive \
  -archivePath "${ARCHIVE_PATH}" \
  -exportPath "${EXPORT_PATH}" \
  -exportOptionsPlist "${EXPORT_OPTIONS}"

EXPORTED_IPA="$(find "${EXPORT_PATH}" -maxdepth 1 -type f -name '*.ipa' | head -n 1 || true)"
if [[ -z "${EXPORTED_IPA}" || ! -f "${EXPORTED_IPA}" ]]; then
  echo "Lỗi: xcodebuild -exportArchive không tạo ra file .ipa." >&2
  exit 1
fi

IPA_OUT="${OUTPUT_DIR}/KeyCrew-ad-hoc.ipa"
rm -f "${IPA_OUT}" "${IPA_OUT}.sha256"
cp "${EXPORTED_IPA}" "${IPA_OUT}"

bash "${SCRIPT_DIR}/verify-ipa.sh" "${IPA_OUT}" ad_hoc "${APP_BUNDLE_ID}"
