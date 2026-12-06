import re

def find_todos(text):
    """Find TODO/FIXME notes. For each line (numbered from 1) find the first match of r"\b(TODO|FIXME)\b[:\s]*(.*)" (case-sensitive). Return a list of (line_number, tag, note) where note is group 2 stripped."""
    lines = text.splitlines()
    results = []
    pattern = re.compile(r"\b(TODO|FIXME)\b[:\s]*(.*)")
    
    for line_number, line in enumerate(lines, start=1):
        match = pattern.search(line)
        if match:
            tag, note = match.groups()
            results.append((line_number, tag, note.strip()))
    
    return results
