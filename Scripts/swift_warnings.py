import re

def unique_warnings(text):
    """Swift compiler output often repeats warnings. Return the number of distinct warnings: lines matching r"^(.+?):(\d+):(\d+): warning: (.*)$" are identified by (file, line, message); column and duplicates are ignored."""
    pattern = re.compile(r"^(.+?):(\d+):(\d+): warning: (.*)$")
    warnings = set()
    
    for line in text.splitlines():
        match = pattern.match(line)
        if match:
            file, line, column, message = match.groups()
            warnings.add((file, line, message))
    
    return len(warnings)
