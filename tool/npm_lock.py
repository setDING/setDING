#!/usr/bin/env python3
"""Tells whether node_modules holds what package-lock.json names (#1773).

`npm outdated` compares the installed packages. After a pull or a rebase that
brings a new package-lock.json, node_modules still holds the old versions, and
the dependency check (tool/check-deps.sh) reported libraries as outdated that
the lock file had already raised. The check asks this tool first and installs
from the lock file (`npm ci`) when the two differ.

  npm_lock.py <directory>    exit 0: in sync, 1: not (or nothing installed)
"""

import json
import os
import sys


def in_sync(directory):
    """True when every installed package has the version of the lock file.

    npm records what it installed in node_modules/.package-lock.json. Packages
    the lock file names but npm left out (optional ones of other platforms)
    do not count.
    """
    try:
        with open(os.path.join(directory, 'package-lock.json'), encoding='utf-8') as f:
            locked = json.load(f).get('packages', {})
        with open(os.path.join(directory, 'node_modules', '.package-lock.json'),
                  encoding='utf-8') as f:
            installed = json.load(f).get('packages', {})
    except (OSError, ValueError):
        return False
    return all(path in locked and locked[path].get('version') == package.get('version')
               for path, package in installed.items())


if __name__ == '__main__':
    sys.exit(0 if in_sync(sys.argv[1]) else 1)
