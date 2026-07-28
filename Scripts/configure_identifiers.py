#!/usr/bin/env python3
"""Replace Pantrio's example identifiers with developer-owned identifiers."""

from __future__ import annotations

import argparse
from pathlib import Path
import sys

TEXT_SUFFIXES = {
    ".swift",
    ".plist",
    ".entitlements",
    ".pbxproj",
    ".xcscheme",
    ".storekit",
    ".xcprivacy",
    ".md",
}
EXCLUDED_PARTS = {".build", ".git", "DerivedData", "ValidationResults"}


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Replace example bundle, App Group, CloudKit, and StoreKit identifiers."
    )
    parser.add_argument("--bundle-id", required=True, help="Base app bundle identifier")
    parser.add_argument("--app-group", required=True, help="App Group identifier")
    parser.add_argument("--cloud-container", required=True, help="iCloud container identifier")
    return parser.parse_args()


def validate_identifier(value: str, label: str) -> None:
    if not value or any(character.isspace() for character in value):
        raise ValueError(f"{label} must be a nonempty identifier without spaces.")


def main() -> int:
    args = parse_arguments()
    validate_identifier(args.bundle_id, "Bundle ID")
    validate_identifier(args.app_group, "App Group")
    validate_identifier(args.cloud_container, "Cloud container")

    root = Path(__file__).resolve().parent.parent
    this_script = Path(__file__).resolve()
    replacements = (
        ("group.com.example.Pantrio", args.app_group),
        ("iCloud.com.example.Pantrio", args.cloud_container),
        ("com.example.Pantrio", args.bundle_id),
    )

    changed: list[Path] = []
    for path in root.rglob("*"):
        if not path.is_file() or path.resolve() == this_script:
            continue
        if EXCLUDED_PARTS.intersection(path.parts):
            continue
        if path.suffix not in TEXT_SUFFIXES:
            continue
        try:
            original = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        updated = original
        for old, new in replacements:
            updated = updated.replace(old, new)
        if updated != original:
            path.write_text(updated, encoding="utf-8")
            changed.append(path.relative_to(root))

    print(f"Updated {len(changed)} files.")
    print(f"App: {args.bundle_id}")
    print(f"Widgets: {args.bundle_id}.widgets")
    print(f"Receipt share: {args.bundle_id}.receipt-share")
    print(f"Tests: {args.bundle_id}Tests")
    print(f"Annual StoreKit product: {args.bundle_id}.pro.annual")
    print(f"Lifetime StoreKit product: {args.bundle_id}.pro.lifetime")
    print(f"App Group: {args.app_group}")
    print(f"CloudKit: {args.cloud_container}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except ValueError as error:
        print(error, file=sys.stderr)
        raise SystemExit(2)
