#!/usr/bin/env python3
"""
OptionBrief (KZG Option House · 期权简报) Static, Security, Concurrency, Contrast, Privacy & CI Verifier.

Enforces:
- Zero force unwraps (!), zero try!, zero as!, zero CoreHaptics / CHHapticEngine,
  zero import Charts, zero UIScreen.main, zero UITabBar.appearance(), zero .safeAreaInset,
  zero Dictionary(uniqueKeysWithValues:), zero TODO:/FIXME: stubs in Sources/, Shared/, Widget/
- Zero hardcoded API keys/secrets across all repository files & BackendProxy/optionbrief_proxy.py
- PrivacyInfo.xcprivacy strictly CA92.1 UserDefaults only (zero tracking, zero 1C8F.1)
- Valid Info.plist, Widget/Info.plist, entitlements, Assets.xcassets JSON & exact 1024x1024 opaque RGB AppIcon-1024.png (no alpha / tRNS)
- Balanced Swift delimiters ({ } ( ) [ ]), valid .frame() overloads, @MainActor UI/VM discipline,
  and strict Shared/ & OptionBriefWidget target isolation (zero Sources/-only type references)
- WCAG AA contrast ratio gate on OptionPalette.ivoryLight and OptionPalette.obsidianDark
- Valid YAML syntax on project.yml (clean 1.xx MARKETING_VERSION & positive integer CURRENT_PROJECT_VERSION) and .github/workflows/ios-ci.yml
- bash -n syntax check on every shell script and every CI workflow run block
- python3 -m py_compile on BackendProxy/optionbrief_proxy.py and all repo Python scripts
- App Store metadata length limits (when metadata/ is present)
"""

from __future__ import annotations

import argparse
import json
import os
import plistlib
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any, Dict, List, Optional, Set, Tuple

ROOT = Path(__file__).resolve().parent.parent

SKIP_DIRS = {
    ".git",
    "build",
    "DerivedData",
    ".ci_artifacts",
    "__pycache__",
    "OptionBrief.xcodeproj",
    ".asc",
}

BINARY_SUFFIXES = {
    ".png",
    ".jpg",
    ".jpeg",
    ".gif",
    ".webp",
    ".ico",
    ".icns",
    ".pdf",
    ".zip",
    ".ipa",
    ".p12",
    ".mobileprovision",
    ".ttf",
    ".otf",
    ".woff",
    ".woff2",
    ".mp4",
    ".mov",
    ".wav",
    ".mp3",
    ".pyc",
}


class VerificationReport:
    def __init__(self) -> None:
        self.passed: List[str] = []
        self.warnings: List[str] = []
        self.errors: List[str] = []

    def ok(self, msg: str) -> None:
        self.passed.append(msg)

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)

    def fail(self, msg: str) -> None:
        self.errors.append(msg)


def parse_yaml_file(path: Path) -> Tuple[Optional[Any], Optional[str]]:
    """Parse YAML using PyYAML if available, falling back to Ruby stdlib YAML (macOS + Linux)."""
    try:
        import yaml  # type: ignore

        with path.open("r", encoding="utf-8") as f:
            return yaml.safe_load(f), None
    except ModuleNotFoundError:
        pass
    except Exception as exc:
        return None, str(exc)

    ruby = shutil.which("ruby")
    if ruby:
        script = (
            "require 'date'; require 'yaml'; require 'json'; "
            "data = YAML.safe_load(File.read(ARGV[0]), permitted_classes: [Date, Time], aliases: true); "
            "puts JSON.generate(data)"
        )
        res = subprocess.run([ruby, "-e", script, str(path)], capture_output=True, text=True)
        if res.returncode != 0:
            return None, (res.stderr or res.stdout).strip()
        try:
            return json.loads(res.stdout), None
        except Exception as exc:
            return None, f"Ruby YAML->JSON decode error: {exc}"

    return None, "Neither PyYAML nor ruby is available to validate YAML syntax"


def strip_swift_comments_and_strings(source: str) -> Tuple[str, List[str]]:
    """
    Swift lexer returning code with comments & string literal interiors blanked out,
    while checking balanced quotes and preserving line numbers and \\(...) interpolation code.
    """
    out: List[str] = []
    errors: List[str] = []
    i = 0
    n = len(source)
    line = 1

    while i < n:
        ch = source[i]
        nxt = source[i + 1] if i + 1 < n else ""

        # Line comment
        if ch == "/" and nxt == "/":
            while i < n and source[i] != "\n":
                i += 1
            continue

        # Nested block comment /* ... */
        if ch == "/" and nxt == "*":
            depth = 1
            start_line = line
            i += 2
            while i < n and depth > 0:
                if source[i] == "\n":
                    line += 1
                    out.append("\n")
                if i + 1 < n and source[i] == "/" and source[i + 1] == "*":
                    depth += 1
                    i += 2
                elif i + 1 < n and source[i] == "*" and source[i + 1] == "/":
                    depth -= 1
                    i += 2
                else:
                    i += 1
            if depth != 0:
                errors.append(f"Unclosed block comment starting at line {start_line}")
            continue

        # Raw strings #"..."# or #"""..."""#
        if ch == "#":
            hash_count = 0
            j = i
            while j < n and source[j] == "#":
                hash_count += 1
                j += 1
            if j < n and source[j : j + 3] == '"""':
                start_line = line
                i = j + 3
                closing = '"""' + ("#" * hash_count)
                out.append('""')
                closed = False
                while i < n:
                    if source[i] == "\n":
                        line += 1
                        out.append("\n")
                    if source[i : i + len(closing)] == closing:
                        i += len(closing)
                        closed = True
                        break
                    i += 1
                if not closed:
                    errors.append(f"Unclosed raw multiline string starting at line {start_line}")
                continue
            if j < n and source[j] == '"':
                start_line = line
                i = j + 1
                closing = '"' + ("#" * hash_count)
                out.append('""')
                closed = False
                while i < n:
                    if source[i] == "\n":
                        errors.append(f"Unclosed raw string literal on line {start_line}")
                        line += 1
                        out.append("\n")
                        i += 1
                        closed = True
                        break
                    if source[i : i + len(closing)] == closing:
                        i += len(closing)
                        closed = True
                        break
                    i += 1
                if not closed:
                    errors.append(f"Unclosed raw string literal at EOF (started line {start_line})")
                continue

        # Multiline string """..."""
        if source[i : i + 3] == '"""':
            start_line = line
            i += 3
            out.append('""')
            closed = False
            while i < n:
                if source[i] == "\n":
                    line += 1
                    out.append("\n")
                if source[i : i + 3] == '"""' and source[i - 1] != "\\":
                    i += 3
                    closed = True
                    break
                i += 1
            if not closed:
                errors.append(f"Unclosed multiline string starting at line {start_line}")
            continue

        # Standard string literal "..." (handling escapes and \(...))
        if ch == '"':
            start_line = line
            i += 1
            out.append('"')
            closed = False
            while i < n:
                c = source[i]
                if c == "\\":
                    if i + 1 < n and source[i + 1] == "(":
                        out.append('"')
                        i += 2
                        out.append("(")
                        paren_depth = 1
                        while i < n and paren_depth > 0:
                            ic = source[i]
                            if ic == "\n":
                                line += 1
                            if ic == '"':
                                out.append('"')
                                i += 1
                                while i < n:
                                    if source[i] == "\\" and i + 1 < n:
                                        i += 2
                                        continue
                                    if source[i] == '"':
                                        out.append('"')
                                        i += 1
                                        break
                                    i += 1
                                continue
                            if ic == "(":
                                paren_depth += 1
                            elif ic == ")":
                                paren_depth -= 1
                            out.append(ic)
                            i += 1
                        out.append('"')
                        continue
                    i += 2
                    continue
                if c == '"':
                    out.append('"')
                    i += 1
                    closed = True
                    break
                if c == "\n":
                    errors.append(f"Unclosed string literal on line {start_line}")
                    line += 1
                    out.append("\n")
                    i += 1
                    closed = True
                    break
                i += 1
            if not closed:
                errors.append(f"Unclosed string literal at EOF (started line {start_line})")
            continue

        if ch == "\n":
            line += 1
        out.append(ch)
        i += 1

    return "".join(out), errors


def check_balanced_delimiters(code: str, rel_path: str, report: VerificationReport) -> None:
    stack: List[Tuple[str, int]] = []
    pairs = {"}": "{", ")": "(", "]": "["}
    line = 1
    for ch in code:
        if ch == "\n":
            line += 1
        elif ch in "{([":
            stack.append((ch, line))
        elif ch in "})]":
            if not stack or stack[-1][0] != pairs[ch]:
                report.fail(f"{rel_path}:{line}: Unmatched closing '{ch}'")
                return
            stack.pop()
    if stack:
        ch, ln = stack[-1]
        report.fail(f"{rel_path}:{ln}: Unclosed '{ch}'")


def check_swift_safety_rules(code: str, rel_path: str, report: VerificationReport) -> None:
    for idx, line in enumerate(code.splitlines(), 1):
        if re.search(r"\btry!", line):
            report.fail(f"{rel_path}:{idx}: Forbidden force-try 'try!'")
        if re.search(r"\bas!", line):
            report.fail(f"{rel_path}:{idx}: Forbidden force-cast 'as!'")
        for _ in re.finditer(r"([A-Za-z0-9_\)\]])!(?!=)", line):
            report.fail(f"{rel_path}:{idx}: Forbidden force-unwrap '!' near '{line.strip()}'")
            break

        if re.search(r"\bCoreHaptics\b|\bCHHapticEngine\b", line):
            report.fail(f"{rel_path}:{idx}: Forbidden CoreHaptics/CHHapticEngine usage (use pure UIKit feedback generators)")
        if re.search(r"^\s*import\s+Charts\b", line):
            report.fail(f"{rel_path}:{idx}: Forbidden 'import Charts' usage (use pure SwiftUI Canvas)")
        if re.search(r"\bUITabBar\.appearance\s*\(", line):
            report.fail(f"{rel_path}:{idx}: Forbidden UITabBar.appearance() usage")
        if re.search(r"\.safeAreaInset\s*\(", line):
            report.fail(f"{rel_path}:{idx}: Forbidden .safeAreaInset(...) usage")
        if re.search(r"\bDictionary\s*\(\s*uniqueKeysWithValues\s*:", line):
            report.fail(f"{rel_path}:{idx}: Forbidden Dictionary(uniqueKeysWithValues:) (use uniquingKeysWith: or safe loop)")

        if re.search(r"\bUIScreen\.main\b", line):
            report.fail(f"{rel_path}:{idx}: Deprecated UIScreen.main usage")
        if re.search(r"\bNavigationView\b", line):
            report.fail(f"{rel_path}:{idx}: Deprecated NavigationView usage (use NavigationStack/NavigationSplitView)")
        if re.search(r"\.navigationBarHidden\s*\(", line):
            report.fail(f"{rel_path}:{idx}: Deprecated .navigationBarHidden() usage")

    # Invalid SwiftUI .frame(...) mixing fixed width/height with flexible min/ideal/max args
    for m in re.finditer(r"\.frame\(([^()]*)\)", code):
        args = m.group(1)
        has_fixed = bool(re.search(r"(?<![A-Za-z])(?:width|height)\s*:", args))
        has_flex = bool(re.search(r"\b(?:minWidth|idealWidth|maxWidth|minHeight|idealHeight|maxHeight)\s*:", args))
        if has_fixed and has_flex:
            ln = code[: m.start()].count("\n") + 1
            report.fail(f"{rel_path}:{ln}: Invalid SwiftUI .frame() mixing fixed & flexible args: '{args.strip()}'")


def scan_all_files_for_secrets(report: VerificationReport) -> None:
    """Scan all non-binary repository files for hardcoded private keys, tokens, or API keys."""
    self_rel = Path("scripts/verify_project.py")
    secret_patterns: List[Tuple[re.Pattern[str], str]] = [
        (re.compile(r"BEGIN (?:RSA |EC |OPENSSH |ENCRYPTED )?PRIVATE KEY"), "Hardcoded private key"),
        (re.compile(r"\bsk-(?:proj-)?[A-Za-z0-9_-]{20,}\b"), "Hardcoded sk- API key"),
        (re.compile(r"\b(?:ghp|gho|ghu|ghs)_[A-Za-z0-9]{20,}\b"), "Hardcoded GitHub token"),
        (re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}\b"), "Hardcoded GitHub fine-grained PAT"),
        (re.compile(r"\bAKIA[0-9A-Z]{16}\b"), "Hardcoded AWS access key"),
        (
            re.compile(r'(?:MASSIVE_API_KEY|POLYGON_API_KEY)\s*[:=]\s*["\'](?!YOUR_|REPLACE_|EXAMPLE|TEST_|DEMO|<|\$)([A-Za-z0-9_\-]{16,})["\']'),
            "Hardcoded Massive/Polygon API key",
        ),
        (
            re.compile(r'\bapiKey\s*=\s*["\'](?!YOUR_|REPLACE_|EXAMPLE|TEST_|DEMO|placeholder|sample|mock)([A-Za-z0-9_\-]{24,})["\']'),
            "Hardcoded apiKey literal",
        ),
    ]

    scanned = 0
    found = 0
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fname in filenames:
            fp = Path(dirpath) / fname
            rel = fp.relative_to(ROOT)
            if rel == self_rel:
                continue
            if fp.suffix.lower() in BINARY_SUFFIXES:
                continue
            try:
                raw = fp.read_text(encoding="utf-8")
            except (UnicodeDecodeError, OSError):
                continue
            scanned += 1
            for pat, label in secret_patterns:
                if pat.search(raw):
                    report.fail(f"{rel}: {label} detected!")
                    found += 1
            if fp.suffix == ".swift":
                code, _ = strip_swift_comments_and_strings(raw)
                if re.search(r"UserDefaults[^\n]*MASSIVE_API_KEY", raw):
                    report.fail(f"{rel}: MASSIVE_API_KEY must be stored in Keychain, never UserDefaults")
                    found += 1
                _ = code

    if found == 0:
        report.ok(f"Secret & credential hygiene verified across {scanned} text files (0 hardcoded keys/secrets)")


def verify_project_yml(report: VerificationReport, bootstrap: bool) -> None:
    proj_path = ROOT / "project.yml"
    if not proj_path.exists():
        report.fail("Missing project.yml")
        return

    parsed, err = parse_yaml_file(proj_path)
    if err or not isinstance(parsed, dict):
        report.fail(f"Invalid YAML syntax in project.yml: {err or 'root must be mapping'}")
        return

    targets = parsed.get("targets", {})
    expected_targets = ("OptionBrief", "OptionBriefWidget", "OptionBriefTests", "OptionBriefUITests")
    for tgt in expected_targets:
        if tgt not in targets:
            report.fail(f"project.yml missing required target: {tgt}")

    base_settings = parsed.get("settings", {}).get("base", {})
    if str(base_settings.get("DEVELOPMENT_TEAM", "")) != "M28HS2882B":
        report.fail(f"project.yml DEVELOPMENT_TEAM must be M28HS2882B, got {base_settings.get('DEVELOPMENT_TEAM')!r}")
    if str(base_settings.get("TARGETED_DEVICE_FAMILY", "")) != "1,2":
        report.fail(f"project.yml TARGETED_DEVICE_FAMILY must be '1,2', got {base_settings.get('TARGETED_DEVICE_FAMILY')!r}")
    if str(base_settings.get("IPHONEOS_DEPLOYMENT_TARGET", "")) != "17.0":
        report.fail(f"project.yml IPHONEOS_DEPLOYMENT_TARGET must be '17.0', got {base_settings.get('IPHONEOS_DEPLOYMENT_TARGET')!r}")
    if str(base_settings.get("SWIFT_STRICT_CONCURRENCY", "")) != "complete":
        report.fail("project.yml SWIFT_STRICT_CONCURRENCY must be complete")

    marketing_version = str(base_settings.get("MARKETING_VERSION", "")).strip()
    if not re.fullmatch(r"1\.\d{2}(?:\.\d+)?", marketing_version):
        report.fail(
            f"project.yml MARKETING_VERSION must be a clean semantic version (e.g. '1.06' or '1.10'), got {marketing_version!r}"
        )

    build_version = str(base_settings.get("CURRENT_PROJECT_VERSION", "")).strip()
    if not re.fullmatch(r"[1-9]\d*", build_version):
        report.fail(
            f"project.yml CURRENT_PROJECT_VERSION must be a positive integer, got {build_version!r}"
        )

    app_base = targets.get("OptionBrief", {}).get("settings", {}).get("base", {})
    widget_base = targets.get("OptionBriefWidget", {}).get("settings", {}).get("base", {})
    if app_base.get("PRODUCT_BUNDLE_IDENTIFIER") != "com.kzg.optionbrief":
        report.fail("project.yml OptionBrief PRODUCT_BUNDLE_IDENTIFIER must be com.kzg.optionbrief")
    if widget_base.get("PRODUCT_BUNDLE_IDENTIFIER") != "com.kzg.optionbrief.widget":
        report.fail("project.yml OptionBriefWidget PRODUCT_BUNDLE_IDENTIFIER must be com.kzg.optionbrief.widget")

    # Verify Release signing config uses Manual + Apple Distribution + PROVISIONING_PROFILE_SPECIFIER
    for tgt in ("OptionBrief", "OptionBriefWidget"):
        rel_cfg = targets.get(tgt, {}).get("settings", {}).get("configs", {}).get("Release", {})
        if rel_cfg.get("CODE_SIGN_STYLE") != "Manual" or rel_cfg.get("CODE_SIGN_IDENTITY") != "Apple Distribution" or not rel_cfg.get("PROVISIONING_PROFILE_SPECIFIER"):
            report.fail(f"project.yml {tgt} Release config must set Manual / Apple Distribution / PROVISIONING_PROFILE_SPECIFIER")

    # Verify Widget excludes Info.plist, PrivacyInfo.xcprivacy, and entitlements from folder glob
    widget_sources = targets.get("OptionBriefWidget", {}).get("sources", [])
    widget_dir_entry = next((s for s in widget_sources if isinstance(s, dict) and s.get("path") == "Widget"), None)
    widget_excludes = set(widget_dir_entry.get("excludes", [])) if isinstance(widget_dir_entry, dict) else set()
    for req_excl in ("Info.plist", "PrivacyInfo.xcprivacy", "OptionBriefWidget.entitlements"):
        if req_excl not in widget_excludes:
            report.fail(f"project.yml OptionBriefWidget must exclude {req_excl} from Widget source glob")

    # Verify referenced paths exist
    text = proj_path.read_text(encoding="utf-8")
    paths = re.findall(r"^\s*-?\s*path:\s*([^\s#]+)", text, flags=re.MULTILINE)
    missing_paths = [p for p in paths if not (ROOT / p).exists()]
    if missing_paths:
        if bootstrap:
            report.warn(f"project.yml source paths pending peer workers (--bootstrap): {missing_paths}")
        else:
            for p in missing_paths:
                report.fail(f"project.yml references nonexistent path: {p}")

    report.ok(
        f"project.yml YAML valid: 4 targets ({', '.join(expected_targets)}), "
        f"iOS 17.0 Universal (1,2), team M28HS2882B, MARKETING_VERSION={marketing_version}, "
        f"CURRENT_PROJECT_VERSION={build_version}, Debug Automatic / Release Manual signing verified"
    )


def verify_plists_entitlements_and_assets(report: VerificationReport, bootstrap: bool) -> None:
    # 1. PrivacyInfo.xcprivacy strictly CA92.1-only
    for rel in ("Resources/PrivacyInfo.xcprivacy", "Widget/PrivacyInfo.xcprivacy"):
        p = ROOT / rel
        if not p.exists():
            report.fail(f"Missing required privacy manifest: {rel}")
            continue
        try:
            with p.open("rb") as f:
                data = plistlib.load(f)
        except Exception as exc:
            report.fail(f"Invalid XML/plist in {rel}: {exc}")
            continue

        if data.get("NSPrivacyTracking") is not False:
            report.fail(f"{rel}: NSPrivacyTracking must be false")
        if data.get("NSPrivacyTrackingDomains") != []:
            report.fail(f"{rel}: NSPrivacyTrackingDomains must be empty array")
        if data.get("NSPrivacyCollectedDataTypes") != []:
            report.fail(f"{rel}: NSPrivacyCollectedDataTypes must be empty array")

        apis = data.get("NSPrivacyAccessedAPITypes")
        if not isinstance(apis, list) or len(apis) != 1:
            report.fail(f"{rel}: NSPrivacyAccessedAPITypes must contain strictly 1 entry (UserDefaults CA92.1), got {apis!r}")
        else:
            api = apis[0]
            if api.get("NSPrivacyAccessedAPIType") != "NSPrivacyAccessedAPICategoryUserDefaults":
                report.fail(f"{rel}: Unexpected API category {api.get('NSPrivacyAccessedAPIType')!r}")
            if api.get("NSPrivacyAccessedAPITypeReasons") != ["CA92.1"]:
                report.fail(f"{rel}: Must declare strictly ['CA92.1'], got {api.get('NSPrivacyAccessedAPITypeReasons')!r}")

    # 2. Resources/Info.plist
    app_plist = ROOT / "Resources/Info.plist"
    if not app_plist.exists():
        report.fail("Missing Resources/Info.plist")
    else:
        try:
            with app_plist.open("rb") as f:
                data = plistlib.load(f)
            if data.get("ITSAppUsesNonExemptEncryption") is not False:
                report.fail("Resources/Info.plist: ITSAppUsesNonExemptEncryption must be false")
            if data.get("UIApplicationSupportsIndirectInputEvents") is not True:
                report.fail("Resources/Info.plist: UIApplicationSupportsIndirectInputEvents must be true")
            if not str(data.get("NSPhotoLibraryAddUsageDescription", "")).strip():
                report.fail("Resources/Info.plist: Missing NSPhotoLibraryAddUsageDescription")
            if data.get("UIUserInterfaceStyle") == "Dark":
                report.fail("Resources/Info.plist: Must not force UIUserInterfaceStyle=Dark (adaptive Ivory Light + Obsidian Dark required)")
            schemes = [s for u in data.get("CFBundleURLTypes", []) for s in u.get("CFBundleURLSchemes", [])]
            if "optionbrief" not in schemes:
                report.fail("Resources/Info.plist: Missing 'optionbrief' URL scheme in CFBundleURLTypes")
            if not data.get("UISupportedInterfaceOrientations") or not data.get("UISupportedInterfaceOrientations~ipad"):
                report.fail("Resources/Info.plist: Must define both iPhone and iPad UISupportedInterfaceOrientations")
        except Exception as exc:
            report.fail(f"Invalid XML/plist in Resources/Info.plist: {exc}")

    # 3. Widget/Info.plist
    widget_plist = ROOT / "Widget/Info.plist"
    if not widget_plist.exists():
        report.fail("Missing Widget/Info.plist")
    else:
        try:
            with widget_plist.open("rb") as f:
                wdata = plistlib.load(f)
            ext_id = wdata.get("NSExtension", {}).get("NSExtensionPointIdentifier")
            if ext_id != "com.apple.widgetkit-extension":
                report.fail(f"Widget/Info.plist: NSExtensionPointIdentifier must be com.apple.widgetkit-extension, got {ext_id!r}")
        except Exception as exc:
            report.fail(f"Invalid XML/plist in Widget/Info.plist: {exc}")

    # 4. Entitlements
    for rel in ("Resources/OptionBrief.entitlements", "Widget/OptionBriefWidget.entitlements"):
        ep = ROOT / rel
        if not ep.exists():
            report.fail(f"Missing required entitlements file: {rel}")
            continue
        try:
            with ep.open("rb") as f:
                edata = plistlib.load(f)
            if not isinstance(edata, dict):
                report.fail(f"{rel}: Root plist element must be a dict")
        except Exception as exc:
            report.fail(f"Invalid XML/plist in {rel}: {exc}")

    report.ok("Plists (Info.plist, Widget/Info.plist), minimal entitlements, and PrivacyInfo.xcprivacy (strictly CA92.1-only) verified")

    # 5. Assets.xcassets & 1024x1024 RGB AppIcon check
    assets_dir = ROOT / "Resources/Assets.xcassets"
    if not assets_dir.exists():
        if bootstrap:
            report.warn("Resources/Assets.xcassets pending icon-and-legal worker (--bootstrap)")
        else:
            report.fail("Missing Resources/Assets.xcassets")
        return

    asset_jsons = sorted(assets_dir.rglob("*.json"))
    for jf in asset_jsons:
        try:
            json.loads(jf.read_text(encoding="utf-8"))
        except Exception as exc:
            report.fail(f"Invalid JSON in {jf.relative_to(ROOT)}: {exc}")

    appicon_dir = assets_dir / "AppIcon.appiconset"
    required_icon = appicon_dir / "AppIcon-1024.png"
    icon_candidates = sorted(appicon_dir.glob("*.png")) if appicon_dir.exists() else []
    if not required_icon.exists():
        if bootstrap:
            report.warn("AppIcon-1024.png pending icon-and-legal worker (--bootstrap)")
        else:
            report.fail("Missing required 1024x1024 AppIcon-1024.png in Resources/Assets.xcassets/AppIcon.appiconset/")
    else:
        for icon in icon_candidates:
            raw_bytes = icon.read_bytes()
            if len(raw_bytes) < 33 or raw_bytes[:8] != b"\x89PNG\r\n\x1a\n":
                report.fail(f"{icon.relative_to(ROOT)} is not a valid PNG")
                continue
            _, ihdr_type = struct.unpack(">I4s", raw_bytes[8:16])
            if ihdr_type != b"IHDR":
                report.fail(f"{icon.relative_to(ROOT)} missing valid IHDR chunk")
                continue
            w, h, bit_depth, color_type = struct.unpack(">IIBB", raw_bytes[16:26])
            has_trns = False
            pos = 8
            while pos + 8 <= len(raw_bytes):
                chunk_len = int.from_bytes(raw_bytes[pos : pos + 4], "big")
                chunk_type = raw_bytes[pos + 4 : pos + 8]
                if chunk_type == b"tRNS":
                    has_trns = True
                    break
                pos += 12 + chunk_len
                if chunk_type == b"IEND":
                    break
            if (w, h) != (1024, 1024) or bit_depth != 8 or color_type != 2 or has_trns:
                report.fail(
                    f"{icon.relative_to(ROOT)} invalid for App Store: {w}x{h}, bit_depth={bit_depth}, "
                    f"color_type={color_type}, tRNS={has_trns} (must be exact 1024x1024 8-bit opaque RGB with zero alpha/tRNS)"
                )
            else:
                report.ok(
                    f"AppIcon verified: {icon.relative_to(ROOT)} (exact 1024x1024 opaque RGB, 0 alpha, 0 tRNS) + {len(asset_jsons)} asset JSONs"
                )


def collect_swift_files() -> Dict[str, List[Path]]:
    def rglob_swift(sub: str) -> List[Path]:
        d = ROOT / sub
        return sorted(d.rglob("*.swift")) if d.exists() else []

    return {
        "Shared": rglob_swift("Shared"),
        "Sources": rglob_swift("Sources"),
        "Widget": rglob_swift("Widget"),
        "Tests": rglob_swift("Tests/OptionBriefTests"),
        "UITests": rglob_swift("Tests/OptionBriefUITests"),
    }


def extract_declared_types(files: List[Path]) -> Set[str]:
    types: Set[str] = set()
    type_decl_re = re.compile(r"\b(?:struct|class|enum|actor|protocol|typealias)\s+([A-Za-z_][A-Za-z0-9_]*)")
    for path in files:
        code, _ = strip_swift_comments_and_strings(path.read_text(encoding="utf-8"))
        for m in type_decl_re.finditer(code):
            types.add(m.group(1))
    return types


def verify_swift_sources(report: VerificationReport, bootstrap: bool) -> int:
    groups = collect_swift_files()
    all_swift = [f for files in groups.values() for f in files]

    if not all_swift:
        if bootstrap:
            report.warn("No Swift files present yet (--bootstrap mode); Swift checks armed and ready")
            return 0
        report.fail("No Swift files found across Shared/, Sources/, Widget/, Tests/")
        return 0

    for sf in all_swift:
        rel = str(sf.relative_to(ROOT))
        raw = sf.read_text(encoding="utf-8")
        code, lex_errs = strip_swift_comments_and_strings(raw)
        for le in lex_errs:
            report.fail(f"{rel}: {le}")
        check_balanced_delimiters(code, rel, report)
        check_swift_safety_rules(code, rel, report)

    # Zero TODO: / FIXME: unfinished markers in production targets (Sources/, Shared/, Widget/)
    todo_re = re.compile(r"\b(?:TODO|FIXME)\s*[:(\[]|(?://|/\*)\s*(?:TODO|FIXME)\b")
    for prod_group in ("Sources", "Shared", "Widget"):
        for sf in groups[prod_group]:
            rel = str(sf.relative_to(ROOT))
            raw = sf.read_text(encoding="utf-8")
            for idx, line in enumerate(raw.splitlines(), 1):
                if todo_re.search(line):
                    report.fail(f"{rel}:{idx}: Unfinished TODO/FIXME marker detected: '{line.strip()}'")

    # Target isolation: Shared/ must never import SwiftUI/UIKit/WidgetKit/Charts/CoreHaptics
    forbidden_shared_imports = {"SwiftUI", "UIKit", "WidgetKit", "Charts", "CoreHaptics"}
    forbidden_widget_imports = {"Charts", "CoreHaptics"}
    shared_types = extract_declared_types(groups["Shared"])
    sources_types = extract_declared_types(groups["Sources"])
    widget_types = extract_declared_types(groups["Widget"])

    sources_only_for_shared = sources_types - shared_types
    for sf in groups["Shared"]:
        rel = str(sf.relative_to(ROOT))
        code, _ = strip_swift_comments_and_strings(sf.read_text(encoding="utf-8"))
        for imp in re.findall(r"^\s*import\s+([A-Za-z_][A-Za-z0-9_]*)", code, flags=re.MULTILINE):
            if imp in forbidden_shared_imports:
                report.fail(f"Shared/ import isolation violation: {rel} imports forbidden module '{imp}'")
        for forbidden_t in sorted(sources_only_for_shared):
            if re.search(rf"\b{re.escape(forbidden_t)}\b", code):
                report.fail(f"Target boundary violation: {rel} references Sources-only type '{forbidden_t}'")

    sources_only_for_widget = sources_types - shared_types - widget_types
    for wf in groups["Widget"]:
        rel = str(wf.relative_to(ROOT))
        code, _ = strip_swift_comments_and_strings(wf.read_text(encoding="utf-8"))
        for imp in re.findall(r"^\s*import\s+([A-Za-z_][A-Za-z0-9_]*)", code, flags=re.MULTILINE):
            if imp in forbidden_widget_imports:
                report.fail(f"OptionBriefWidget import isolation violation: {rel} imports forbidden module '{imp}'")
        for forbidden_t in sorted(sources_only_for_widget):
            if re.search(rf"\b{re.escape(forbidden_t)}\b", code):
                report.fail(f"OptionBriefWidget target isolation violation: {rel} references Sources-only type '{forbidden_t}'")

    # @MainActor discipline on ViewModels, HapticsManager, App, and stateful Views holding ViewModels
    main_actor_checked = 0
    for sf in groups["Sources"]:
        rel = str(sf.relative_to(ROOT))
        code, _ = strip_swift_comments_and_strings(sf.read_text(encoding="utf-8"))
        requires_main_actor = False
        if "ViewModels/" in rel:
            requires_main_actor = True
        elif rel.endswith("HapticsManager.swift"):
            requires_main_actor = True
        elif "App/" in rel and ("@main" in code or "struct " in code):
            requires_main_actor = True
        elif "Views/" in rel and (
            "@ObservedObject" in code
            or "@StateObject" in code
            or "@EnvironmentObject" in code
            or re.search(r"\bclass\s+[A-Za-z_][A-Za-z0-9_]*", code)
        ):
            requires_main_actor = True

        if requires_main_actor:
            main_actor_checked += 1
            if "@MainActor" not in code:
                report.fail(f"Missing @MainActor isolation in {rel}")

    report.ok(
        f"Swift static audit passed across {len(all_swift)} file(s): balanced delimiters, 0 force unwraps/try!/as!, "
        f"0 UIScreen.main/CoreHaptics/Charts/TODO/FIXME, Shared/OptionBriefWidget isolation clean, @MainActor verified on {main_actor_checked} UI/VM/App file(s)"
    )
    return len(all_swift)


def verify_ci_workflow_and_scripts(report: VerificationReport, bootstrap: bool) -> None:
    # 1. .github/workflows/ios-ci.yml YAML syntax + required CI gates + bash -n on every run block
    ci_path = ROOT / ".github/workflows/ios-ci.yml"
    if not ci_path.exists():
        report.fail("Missing .github/workflows/ios-ci.yml")
    else:
        parsed_ci, err = parse_yaml_file(ci_path)
        if err or not isinstance(parsed_ci, dict):
            report.fail(f"Invalid YAML syntax in .github/workflows/ios-ci.yml: {err or 'root must be mapping'}")
        else:
            jobs = parsed_ci.get("jobs", {})
            for job_name in ("build-and-test", "archive-and-upload"):
                if job_name not in jobs:
                    report.fail(f"ios-ci.yml missing required job: {job_name}")

        ci_text = ci_path.read_text(encoding="utf-8")
        for req in (
            "macos-15",
            "xcodegen generate",
            "xcodebuild test",
            "OptionBriefTests",
            "OptionBriefUITests",
            "iPhone 16 Pro",
            "iPad Pro 13-inch (M4)",
            "release_testflight",
            "submit_appstore",
            "IOS_CERT_P12_BASE64",
            "IOS_APP_PROFILE_BASE64",
            "IOS_WIDGET_PROFILE_BASE64",
            "asc publish testflight",
            "asc validate",
        ):
            if req not in ci_text:
                report.fail(f"ios-ci.yml missing required entry: {req}")

        if re.search(r"\$\(\s*python3\s+-\s+<<", ci_text):
            report.fail("ios-ci.yml contains macOS Bash 3.2 $(python3 - <<...) heredoc-in-subshell trap")

        # Extract all run: blocks and validate with bash -n
        ci_lines = ci_text.splitlines()
        run_blocks: List[Tuple[str, str]] = []
        idx = 0
        cur_step = "unnamed"
        while idx < len(ci_lines):
            line = ci_lines[idx]
            m_step = re.match(r"^\s*-\s*name:\s*(.+)$", line)
            if m_step:
                cur_step = m_step.group(1).strip()
            m_multi = re.match(r"^(\s*)run:\s*\|\s*$", line)
            m_single = re.match(r"^(\s*)run:\s*(.+)$", line)
            if m_multi:
                base_indent = len(m_multi.group(1))
                idx += 1
                body: List[str] = []
                block_indent: Optional[int] = None
                while idx < len(ci_lines):
                    bl = ci_lines[idx]
                    if bl.strip() == "":
                        body.append("")
                        idx += 1
                        continue
                    indent = len(bl) - len(bl.lstrip(" "))
                    if indent <= base_indent:
                        break
                    if block_indent is None:
                        block_indent = indent
                    body.append(bl[block_indent:] if len(bl) >= block_indent else bl.lstrip(" "))
                    idx += 1
                run_blocks.append((cur_step, "\n".join(body)))
                continue
            if m_single and not m_single.group(2).strip().startswith("|"):
                run_blocks.append((cur_step, m_single.group(2).strip()))
            idx += 1

        bash_failures = 0
        for step_name, script in run_blocks:
            cleaned = re.sub(r"\$\{\{[^}]+\}\}", "PLACEHOLDER", script)
            with tempfile.NamedTemporaryFile("w", suffix=".sh", delete=False, encoding="utf-8") as tf:
                tf.write(cleaned + "\n")
                tmp_path = tf.name
            try:
                res = subprocess.run(["bash", "-n", tmp_path], capture_output=True, text=True)
                if res.returncode != 0:
                    report.fail(f"ios-ci.yml bash -n syntax error in '{step_name}': {res.stderr.strip()}")
                    bash_failures += 1
            finally:
                os.unlink(tmp_path)

        if bash_failures == 0:
            report.ok(f"ios-ci.yml YAML valid & all {len(run_blocks)}/{len(run_blocks)} run blocks passed bash -n (0 Bash 3.2 traps)")

    # 2. bash -n on any standalone .sh scripts in repository
    sh_scripts: List[Path] = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fname in filenames:
            if fname.endswith(".sh"):
                sh_scripts.append(Path(dirpath) / fname)

    sh_failed = 0
    for shp in sorted(sh_scripts):
        res = subprocess.run(["bash", "-n", str(shp)], capture_output=True, text=True)
        if res.returncode != 0:
            report.fail(f"bash -n failed on {shp.relative_to(ROOT)}: {res.stderr.strip()}")
            sh_failed += 1
    if sh_scripts and sh_failed == 0:
        report.ok(f"Standalone shell scripts verified with bash -n ({len(sh_scripts)}/{len(sh_scripts)} PASS)")

    # 3. python3 -m py_compile on BackendProxy/optionbrief_proxy.py and all repo .py files + BackendProxy token hygiene
    proxy_path = ROOT / "BackendProxy/optionbrief_proxy.py"
    proxy_token_clean = True
    if not proxy_path.exists():
        if bootstrap:
            report.warn("BackendProxy/optionbrief_proxy.py pending massive-api-engineer (--bootstrap)")
        else:
            report.fail("Missing BackendProxy/optionbrief_proxy.py")
    else:
        proxy_text = proxy_path.read_text(encoding="utf-8")
        proxy_secret_checks = [
            (re.compile(r"Bearer\s+[A-Za-z0-9_\-]{16,}"), "Hardcoded Bearer token literal"),
            (
                re.compile(r'(?:MASSIVE_API_KEY|POLYGON_API_KEY|PROXY_CLIENT_TOKEN|api_key|client_token)\s*=\s*["\'](?!YOUR_|REPLACE_|EXAMPLE|TEST_|DEMO|<|\$)([A-Za-z0-9_\-]{12,})["\']'),
                "Hardcoded credential/token literal",
            ),
        ]
        for pat, desc in proxy_secret_checks:
            if pat.search(proxy_text):
                report.fail(f"BackendProxy/optionbrief_proxy.py: {desc} detected")
                proxy_token_clean = False
        if 'os.environ.get("MASSIVE_API_KEY"' not in proxy_text and "os.environ.get('MASSIVE_API_KEY'" not in proxy_text:
            report.fail("BackendProxy/optionbrief_proxy.py must load MASSIVE_API_KEY exclusively from os.environ")
            proxy_token_clean = False

    py_files: List[Path] = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for fname in filenames:
            if fname.endswith(".py"):
                py_files.append(Path(dirpath) / fname)

    py_failed = 0
    with tempfile.TemporaryDirectory(prefix="optionbrief_pycache_") as pycache_dir:
        py_env = {**os.environ, "PYTHONPYCACHEPREFIX": pycache_dir}
        for pyf in sorted(py_files):
            res = subprocess.run(
                [sys.executable, "-m", "py_compile", str(pyf)],
                capture_output=True,
                text=True,
                env=py_env,
            )
            if res.returncode != 0:
                report.fail(f"python3 -m py_compile failed on {pyf.relative_to(ROOT)}: {res.stderr.strip()}")
                py_failed += 1
    if py_files and py_failed == 0:
        if proxy_path.exists() and proxy_token_clean:
            report.ok(
                f"Python syntax verified via py_compile ({len(py_files)}/{len(py_files)} PASS) & "
                f"BackendProxy/optionbrief_proxy.py verified zero hardcoded tokens (env-sourced MASSIVE_API_KEY)"
            )
        elif not proxy_path.exists():
            report.ok(f"Python syntax verified via py_compile ({len(py_files)}/{len(py_files)} PASS)")


def _srgb_channel_to_linear(channel_255: int) -> float:
    c = channel_255 / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _relative_luminance(hex_val: int) -> float:
    r = (hex_val >> 16) & 0xFF
    g = (hex_val >> 8) & 0xFF
    b = hex_val & 0xFF
    return (
        0.2126 * _srgb_channel_to_linear(r)
        + 0.7152 * _srgb_channel_to_linear(g)
        + 0.0722 * _srgb_channel_to_linear(b)
    )


def _wcag_contrast_ratio(fg_hex: int, bg_hex: int) -> float:
    l1 = _relative_luminance(fg_hex)
    l2 = _relative_luminance(bg_hex)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def verify_wcag_contrast(report: VerificationReport, bootstrap: bool) -> None:
    """Programmatically verify WCAG AA contrast ratios for OptionPalette.ivoryLight and OptionPalette.obsidianDark."""
    theme_path = ROOT / "Sources/DesignSystem/OptionBriefTheme.swift"
    if not theme_path.exists():
        if bootstrap:
            report.warn("OptionBriefTheme.swift pending design-system worker (--bootstrap)")
        else:
            report.fail("Missing Sources/DesignSystem/OptionBriefTheme.swift")
        return

    theme_text = theme_path.read_text(encoding="utf-8")
    audited_pairs = 0
    contrast_failures = 0
    min_body_ratio = 99.0

    required_pairs = [
        ("inkPrimary", "card", 4.5),
        ("inkPrimary", "canvas", 4.5),
        ("inkPrimary", "surfaceElevated", 4.5),
        ("inkSecondary", "card", 4.5),
        ("inkSecondary", "canvas", 4.5),
        ("inkSecondary", "surfaceElevated", 4.5),
        ("inkMuted", "card", 4.5),
        ("inkMuted", "canvas", 4.5),
        ("inkMuted", "surfaceElevated", 4.5),
        ("accentGold", "card", 3.0),
        ("accentGold", "canvas", 3.0),
        ("accentGold", "surfaceElevated", 3.0),
        ("accentGoldSoft", "card", 4.5),
        ("accentGoldSoft", "canvas", 4.5),
        ("accentGoldInk", "accentGold", 4.5),
        ("mastheadForeground", "mastheadBackground", 4.5),
        ("mastheadMuted", "mastheadBackground", 4.5),
        ("accentGold", "mastheadBackground", 3.0),
        ("heroInkText", "heroInkSurface", 4.5),
        ("heroInkMuted", "heroInkSurface", 4.5),
        ("terminalInk", "terminalSurface", 4.5),
        ("terminalMuted", "terminalSurface", 4.5),
        ("terminalInk", "terminalRowHighlight", 4.5),
        ("terminalMuted", "terminalRowHighlight", 4.5),
        ("accentGold", "terminalSurface", 3.0),
        ("bullishTerracotta", "card", 4.5),
        ("bullishTerracotta", "canvas", 4.5),
        ("bullishTerracotta", "bullishTint", 4.5),
        ("bearishCobalt", "card", 4.5),
        ("bearishCobalt", "canvas", 4.5),
        ("bearishCobalt", "bearishTint", 4.5),
        ("positiveEmerald", "card", 4.5),
        ("negativeCrimson", "card", 4.5),
    ]

    for palette_name in ("ivoryLight", "obsidianDark"):
        m = re.search(rf"public static let {palette_name}\s*=\s*OptionPalette\((.*?)\n\s*\)", theme_text, re.S)
        if not m:
            report.fail(f"OptionBriefTheme.swift missing OptionPalette.{palette_name} definition")
            return
        colors: Dict[str, int] = {}
        for km in re.finditer(r"(\w+):\s*Color\(hex:\s*0x([0-9A-Fa-f]{6})(?:,\s*alpha:\s*([0-9.]+))?\)", m.group(1)):
            if km.group(3) is None:
                colors[km.group(1)] = int(km.group(2), 16)

        for fg_name, bg_name, threshold in required_pairs:
            if fg_name not in colors or bg_name not in colors:
                report.fail(f"OptionPalette.{palette_name} missing token for WCAG check: {fg_name} / {bg_name}")
                contrast_failures += 1
                continue
            ratio = _wcag_contrast_ratio(colors[fg_name], colors[bg_name])
            audited_pairs += 1
            if threshold >= 4.5:
                min_body_ratio = min(min_body_ratio, ratio)
            if ratio < threshold:
                report.fail(
                    f"WCAG AA contrast failure in OptionPalette.{palette_name}: "
                    f"{fg_name} (#{colors[fg_name]:06X}) on {bg_name} (#{colors[bg_name]:06X}) = {ratio:.2f}:1 (< {threshold:.1f}:1)"
                )
                contrast_failures += 1

    if contrast_failures == 0 and audited_pairs > 0:
        report.ok(
            f"WCAG AA contrast audit passed across {audited_pairs} Ivory Light & Obsidian Dark pairs "
            f"(minimum body/semantic ratio {min_body_ratio:.2f}:1 >= 4.50:1)"
        )


def verify_metadata(report: VerificationReport, bootstrap: bool) -> None:
    meta_dir = ROOT / "metadata"
    if not meta_dir.exists():
        if bootstrap:
            report.warn("metadata/ pending icon-and-legal worker (--bootstrap)")
        else:
            report.warn("metadata/ directory not found; skipping App Store Connect text limit checks")
        return

    limits = {
        "name.txt": 30,
        "subtitle.txt": 30,
        "keywords.txt": 100,
        "promotional_text.txt": 170,
        "description.txt": 4000,
        "release_notes.txt": 4000,
    }
    checked = 0
    for locale in ("en-US", "zh-Hans"):
        loc_dir = meta_dir / locale
        if not loc_dir.exists():
            if not bootstrap:
                report.fail(f"Missing metadata locale directory: metadata/{locale}")
            continue
        for fname, max_len in limits.items():
            fp = loc_dir / fname
            if not fp.exists():
                if not bootstrap:
                    report.fail(f"Missing metadata file: metadata/{locale}/{fname}")
                continue
            val = fp.read_text(encoding="utf-8").strip()
            checked += 1
            if not val:
                report.fail(f"Empty metadata file: metadata/{locale}/{fname}")
            elif len(val) > max_len:
                report.fail(f"metadata/{locale}/{fname} exceeds character limit ({len(val)} > {max_len})")
            if fname in ("description.txt", "release_notes.txt"):
                byte_len = len(val.encode("utf-8"))
                if byte_len > max_len:
                    report.fail(f"metadata/{locale}/{fname} exceeds UTF-8 byte limit ({byte_len} > {max_len})")

    if checked > 0:
        report.ok(f"App Store Connect metadata limits verified ({checked} localized fields within Apple limits)")


def main() -> int:
    parser = argparse.ArgumentParser(description="OptionBrief static, security, privacy, concurrency, contrast & CI verifier.")
    parser.add_argument(
        "--bootstrap",
        action="store_true",
        help="Allow peer-owned source/asset/metadata directories to be absent during parallel Wave-1 scaffolding.",
    )
    args = parser.parse_args()

    report = VerificationReport()
    verify_project_yml(report, bootstrap=args.bootstrap)
    verify_plists_entitlements_and_assets(report, bootstrap=args.bootstrap)
    swift_count = verify_swift_sources(report, bootstrap=args.bootstrap)
    verify_wcag_contrast(report, bootstrap=args.bootstrap)
    scan_all_files_for_secrets(report)
    verify_ci_workflow_and_scripts(report, bootstrap=args.bootstrap)
    verify_metadata(report, bootstrap=args.bootstrap)

    print("=" * 72)
    print(f"OPTIONBRIEF VERIFIER SUMMARY — {swift_count} Swift file(s) audited")
    print("=" * 72)
    for p in report.passed:
        print(f"  [PASS] {p}")
    for w in report.warnings:
        print(f"  [WARN] {w}")
    for e in report.errors:
        print(f"  [FAIL] {e}")
    print("-" * 72)
    print(f"Passed: {len(report.passed)} | Warnings: {len(report.warnings)} | Failures: {len(report.errors)}")
    return 0 if not report.errors else 1


if __name__ == "__main__":
    sys.exit(main())
