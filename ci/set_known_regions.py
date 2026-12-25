#!/usr/bin/env python3
"""xcodegen generate 뒤에 Xcode 프로젝트의 지원 언어(knownRegions)를 Base · en · ko 로 맞춘다.

XcodeGen 은 .lproj 폴더로만 언어를 찾아서 String Catalog(.xcstrings)의 영어를 knownRegions 에 넣지 않는다.
사용: python3 ci/set_known_regions.py ci/DaycutCI.xcodeproj
"""
import re
import sys
from pathlib import Path

REGIONS = ["Base", "en", "ko"]

def main() -> int:
    project = Path(sys.argv[1] if len(sys.argv) > 1 else "ci/DaycutCI.xcodeproj") / "project.pbxproj"
    text = project.read_text(encoding="utf-8")
    pattern = re.compile(r"knownRegions = \((.*?)\);", re.S)
    match = pattern.search(text)
    if not match:
        print(f"knownRegions 를 찾지 못했어요: {project}", file=sys.stderr)
        return 1
    before = [r.strip().strip('"') for r in match.group(1).split(",") if r.strip()]
    regions = sorted(set(before) | set(REGIONS), key=lambda r: (r != "Base", r))
    body = "".join(f"\n\t\t\t\t{r}," for r in regions) + "\n\t\t\t"
    text = text[:match.start()] + f"knownRegions = ({body});" + text[match.end():]
    project.write_text(text, encoding="utf-8")
    print(f"knownRegions: {before} -> {regions}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
