#!/usr/bin/env python3
"""Counts the lines that git knows, by kind and by part: python3 tools/count_lines.py

Blank lines are left out of "lines". A line that holds only a comment is counted apart. What a program wrote
(the texts in Dart, the classes and the former versions of the database) is counted apart too, for nobody typed it.
"""
import re
import subprocess
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CODE = {'.dart', '.kt', '.java', '.swift', '.py', '.sh', '.m', '.h'}
CONFIG = {'.yaml', '.yml', '.json', '.gradle', '.kts', '.properties', '.xml', '.plist', '.toml', '.lock',
          '.xcconfig', '.pbxproj', '.storyboard', '.xcscheme', '.entitlements', '.pro', '.txt'}
GENERATED = re.compile(r'\.g\.dart$|app_localizations\w*\.dart$|/GeneratedPluginRegistrant|\.lock$|/currency_table\.dart$|/drift_schemas/')
COMMENT = re.compile(r'\s*(//|#(?!!)|/\*|\*/|\* |\*$|<!--)')


def kind(path):
    name = '/' + path
    suffix = Path(path).suffix
    if GENERATED.search(name):
        return 'Generated'
    if suffix in {'.md', '.html'}:
        return 'Spec, plan and docs'
    if suffix == '.arb':
        return 'Texts (French, English)'
    is_test = '/test/' in name or '/integration_test/' in name or '/test_' in name or '/androidTest/' in name
    if is_test:
        return 'Tests' if suffix in CODE else 'Test data'
    # Scripts without an ending: tool/check, tool/setup.
    if suffix in CODE or not suffix and '/tool' in name:
        return 'Code'
    return 'Config' if suffix in CONFIG or not suffix or Path(path).name.startswith('.') else 'Other'


def part(path):
    top = path.split('/')
    return '/'.join(top[:2]) if top[0] == 'packages' else top[0] if len(top) > 1 else '(root)'


def main():
    paths = subprocess.run(['git', '-C', str(ROOT), 'ls-files', '-z'], check=True, capture_output=True)
    kinds = defaultdict(lambda: [0, 0, 0])
    parts = defaultdict(lambda: [0, 0])
    for path in filter(None, paths.stdout.decode().split('\0')):
        try:
            lines = (ROOT / path).read_text(encoding='utf-8').splitlines()
        except (UnicodeDecodeError, FileNotFoundError, IsADirectoryError):
            continue  # a picture, a font, or a file deleted and not committed yet
        which = kind(path)
        full = [line for line in lines if line.strip()]
        comments = sum(1 for line in full if COMMENT.match(line)) if which in {'Code', 'Tests'} else 0
        row = kinds[which]
        row[0] += 1
        row[1] += len(full) - comments
        row[2] += comments
        if which in {'Code', 'Tests'}:
            parts[part(path)][which == 'Tests'] += len(full) - comments
    print(f'{"":26}{"files":>8}{"lines":>10}{"comments":>10}')
    for name, (files, lines, comments) in sorted(kinds.items(), key=lambda item: -item[1][1]):
        print(f'{name:26}{files:>8,}{lines:>10,}{comments:>10,}')
    print(f'\n{"":26}{"code":>8}{"tests":>10}')
    for name, (code, tests) in sorted(parts.items(), key=lambda item: -sum(item[1])):
        print(f'{name:26}{code:>8,}{tests:>10,}')
    code, tests = kinds['Code'][1], kinds['Tests'][1]
    print(f'\nFor each line of code, {tests / code:.2f} lines of tests.')


if __name__ == '__main__':
    main()
