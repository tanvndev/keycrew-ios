#!/usr/bin/env python3
"""Static validator for KeyCrew repository on Linux (stdlib only)."""

from __future__ import annotations

import json
import plistlib
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ERRORS: list[str] = []


def check(condition: bool, message: str) -> None:
    if not condition:
        ERRORS.append(message)


def check_plists() -> None:
    app_plist_path = ROOT / "KeyCrew/Info.plist"
    kb_plist_path = ROOT / "KeyCrewKeyboard/Info.plist"
    for path in (app_plist_path, kb_plist_path):
        check(path.is_file(), f"Missing plist: {path.relative_to(ROOT)}")
        if path.is_file():
            try:
                with path.open("rb") as f:
                    data = plistlib.load(f)
                check(isinstance(data, dict), f"Plist root is not dict: {path.relative_to(ROOT)}")
            except Exception as exc:
                ERRORS.append(f"Invalid plist {path.relative_to(ROOT)}: {exc}")

    if kb_plist_path.is_file():
        with kb_plist_path.open("rb") as f:
            kb = plistlib.load(f)
        ns_ext = kb.get("NSExtension", {})
        check(
            ns_ext.get("NSExtensionPointIdentifier") == "com.apple.keyboard-service",
            "KeyCrewKeyboard NSExtensionPointIdentifier must be com.apple.keyboard-service",
        )
        attrs = ns_ext.get("NSExtensionAttributes", {})
        check(
            isinstance(attrs.get("RequestsOpenAccess"), bool),
            f"KeyCrewKeyboard RequestsOpenAccess must be boolean, got {attrs.get('RequestsOpenAccess')!r}",
        )
        check(
            ns_ext.get("NSExtensionPrincipalClass") == "$(PRODUCT_MODULE_NAME).KeyboardViewController",
            "KeyCrewKeyboard NSExtensionPrincipalClass mismatch",
        )


def check_asset_catalogs() -> None:
    xcassets = ROOT / "KeyCrew/Resources/Assets.xcassets"
    check(xcassets.is_dir(), "Missing Assets.xcassets")
    for json_file in sorted(xcassets.rglob("*.json")):
        try:
            data = json.loads(json_file.read_text(encoding="utf-8"))
        except Exception as exc:
            ERRORS.append(f"Invalid JSON {json_file.relative_to(ROOT)}: {exc}")
            continue
        for img in data.get("images", []):
            filename = img.get("filename")
            if filename:
                img_path = json_file.parent / filename
                check(img_path.is_file(), f"Missing asset file: {img_path.relative_to(ROOT)}")
            elif json_file.parent.name.endswith(".imageset") or json_file.parent.name.endswith(".appiconset"):
                ERRORS.append(f"Unassigned image slot in {json_file.relative_to(ROOT)}: {img}")


def check_yaml_sanity() -> None:
    yaml_files = [
        ROOT / "project.yml",
        ROOT / ".github/workflows/ci.yml",
        ROOT / ".github/workflows/build-ipa.yml",
    ]
    for path in yaml_files:
        check(path.is_file(), f"Missing YAML file: {path.relative_to(ROOT)}")
        if not path.is_file():
            continue
        text = path.read_text(encoding="utf-8")
        for idx, line in enumerate(text.splitlines(), start=1):
            if "\t" in line:
                ERRORS.append(f"Tab character in YAML {path.relative_to(ROOT)}:{idx}")
        # Validate with PyYAML if available.
        try:
            import yaml  # type: ignore
            yaml.safe_load(text)
        except ModuleNotFoundError:
            pass
        except Exception as exc:
            ERRORS.append(f"YAML parse error in {path.relative_to(ROOT)}: {exc}")

    proj_text = (ROOT / "project.yml").read_text(encoding="utf-8")
    for token in ("KeyCrew:", "KeyCrewKeyboard:", "KeyCrewTests:", "KeyCrewCore:", 'iOS: "16.0"', "embed: true", "APPLICATION_EXTENSION_API_ONLY: YES", "SKIP_INSTALL: YES"):
        check(token in proj_text, f"project.yml missing expected token: {token}")
    check(re.search(r'DEVELOPMENT_TEAM:\s*"[A-Z0-9]{10}"', proj_text) is None, "Hardcoded DEVELOPMENT_TEAM found in project.yml")

    build_wf = (ROOT / ".github/workflows/build-ipa.yml").read_text(encoding="utf-8")
    for token in ("workflow_dispatch:", "unsigned", "ad_hoc", "contents: read", "APPLE_TEAM_ID", "BUILD_CERTIFICATE_BASE64", "P12_PASSWORD", "APP_PROFILE_BASE64", "KEYBOARD_PROFILE_BASE64", "KEYCHAIN_PASSWORD"):
        check(token in build_wf, f"build-ipa.yml missing expected token: {token}")
    check("pull_request:" not in build_wf, "build-ipa.yml must not run on pull_request")

    ci_wf = (ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8")
    check("secrets." not in ci_wf, "ci.yml must not reference signing secrets")


def check_shell_scripts() -> None:
    scripts = sorted((ROOT / "scripts").glob("*.sh"))
    check(len(scripts) >= 3, "Expected generate-project.sh, build-ipa.sh, verify-ipa.sh")
    for script in scripts:
        text = script.read_text(encoding="utf-8")
        check("set -euo pipefail" in text, f"{script.name} missing 'set -euo pipefail'")
        res = subprocess.run(["bash", "-n", str(script)], capture_output=True, text=True)
        check(res.returncode == 0, f"bash -n failed for {script.name}: {res.stderr.strip()}")


def check_source_hygiene() -> None:
    core_files = list((ROOT / "KeyCrewCore/Sources").rglob("*.swift"))
    check(len(core_files) >= 6, "Expected KeyCrewCore source files")
    for f in core_files:
        text = f.read_text(encoding="utf-8")
        check("import UIKit" not in text and "import SwiftUI" not in text, f"KeyCrewCore must not import UIKit/SwiftUI: {f.relative_to(ROOT)}")

    swift_files = (
        list((ROOT / "KeyCrewCore/Sources").rglob("*.swift"))
        + list((ROOT / "SharedKeyboardUI").rglob("*.swift"))
        + list((ROOT / "KeyCrew/Sources").rglob("*.swift"))
        + list((ROOT / "KeyCrewKeyboard/Sources").rglob("*.swift"))
    )
    for f in swift_files:
        text = f.read_text(encoding="utf-8")
        rel = f.relative_to(ROOT)
        check("TODO" not in text and "FIXME" not in text, f"Unfinished TODO/FIXME in {rel}")
        check("UIPasteboard" not in text, f"Forbidden clipboard access in {rel}")
        check("URLSession" not in text and "WKWebView" not in text, f"Forbidden network API in {rel}")
        check("AVAudioSession" not in text and "SFSpeechRecognizer" not in text, f"Forbidden mic API in {rel}")
        check("print(" not in text and "NSLog(" not in text and "os_log(" not in text, f"Unexpected logging call in {rel}")
        check(
            re.search(r'"group\.[A-Za-z0-9_.-]+"|com\.apple\.security\.application-groups', text) is None,
            f"Forbidden App Group reference in {rel}",
        )
        check(".topBarTrailing" not in text, f"iOS 17-only .topBarTrailing used in {rel} (target is iOS 16.0)")
        check("UIScreen.main" not in text, f"Deprecated UIScreen.main used in {rel}")
        check("try!" not in text, f"Unsafe try! used in {rel}")

    forbidden_files = list(ROOT.rglob("*.p12")) + list(ROOT.rglob("*.mobileprovision")) + list(ROOT.rglob("*.key")) + list(ROOT.rglob("*.cer"))
    check(len(forbidden_files) == 0, f"Forbidden credential files present: {[str(p.relative_to(ROOT)) for p in forbidden_files]}")


def main() -> int:
    check_plists()
    check_asset_catalogs()
    check_yaml_sanity()
    check_shell_scripts()
    check_source_hygiene()

    if ERRORS:
        print("VALIDATION FAILED:")
        for err in ERRORS:
            print(f"  - {err}")
        return 1

    print("KeyCrew static validation passed (plists, assets, YAML, shell scripts, source hygiene).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
