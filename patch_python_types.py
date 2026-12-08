#!/usr/bin/env python
import os
import sys
import re

def patch_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        lines = f.readlines()

    if not any('dict[' in line for line in lines):
        return

    new_lines = []
    dict_found = False
    future_imports_end = 0

    for i, line in enumerate(lines):
        if 'dict[' in line:
            line = line.replace('dict[', 'Dict[')
            dict_found = True
        
        if line.startswith('from __future__ import'):
            future_imports_end = i + 1
            
        new_lines.append(line)

    if dict_found:
        # Ensure Dict is imported from typing
        import_line = 'from typing import Dict\n'
        
        # Check if Dict is already imported from typing
        already_imported = False
        for line in lines:
            if 'from typing import' in line and 'Dict' in line:
                already_imported = True
                break
        
        if not already_imported:
            # Insert import after future imports or at the top
            new_lines.insert(future_imports_end, import_line)

    with open(filepath, 'w', encoding='utf-8') as f:
        f.writelines(new_lines)

if __name__ == "__main__":
    target_dirs = sys.argv[1:]
    for target_dir in target_dirs:
        for root, _, files in os.walk(target_dir):
            for file in files:
                if file.endswith('.py'):
                    patch_file(os.path.join(root, file))
