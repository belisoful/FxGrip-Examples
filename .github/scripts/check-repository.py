#!/usr/bin/env python3
"""Checks that the repository holds none of Apple's unchanged files and that the pages' links work."""

import os
import re
import subprocess
import sys

root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(root)
problems = []

tracked = set(subprocess.run(["git", "ls-files", "-z"], capture_output=True, text=True, check=True).stdout.split("\0")) - {""}
with open("Scripts/apple-files.txt", encoding="utf-8") as listing:
    apple = [line for line in listing.read().splitlines() if line]

for path in apple:
    if path in tracked:
        problems.append(f"{path} is Apple's and must not be in the repository")

ignored = subprocess.run(["git", "check-ignore", "--no-index", "-z", "--stdin"], input="\0".join(apple), capture_output=True, text=True).stdout.split("\0")
for path in sorted(set(apple) - set(ignored)):
    problems.append(f"{path} is Apple's and .gitignore does not list it")

links = 0
for page in sorted(path for path in tracked if path.endswith((".html", ".md"))):
    with open(page, encoding="utf-8") as file:
        text = file.read()
    pattern = r'(?:href|src)="([^"]+)"' if page.endswith(".html") else r"\]\(([^)\s]+)\)"
    for target in re.findall(pattern, text):
        if re.match(r"[a-z]+:|#", target):
            continue
        links += 1
        path = os.path.normpath(os.path.join(os.path.dirname(page), target.split("#")[0]))
        if path not in tracked and not any(name.startswith(path + "/") for name in tracked):
            problems.append(f"{page} links to {target}, which is not in the repository")

for problem in problems:
    print(f"::error::{problem}")
print(f"{len(tracked)} files, {len(apple)} Apple files listed, {links} links, {len(problems)} problems")
sys.exit(1 if problems else 0)
