import re
from collections import defaultdict

def count_levels(text):
    """Count log lines by level. A line's level is the first of the tokens "[DEBUG]", "[INFO]", "[WARN]", "[WARNING]", "[ERROR]" found in it, case-insensitive; "[WARNING]" counts as "WARN". Return a dict with keys DEBUG, INFO, WARN, ERROR (all present, zero if none). Lines with no level are ignored."""
    levels = defaultdict(int)
    level_tokens = re.compile(r'\[(DEBUG|INFO|WARN|WARNING|ERROR)\]', re.IGNORECASE)
    
    for line in text.splitlines():
        match = level_tokens.search(line)
        if match:
            level = match.group(1).upper()
            if level == "WARNING":
                level = "WARN"
            levels[level] += 1
    
    return {"DEBUG": levels["DEBUG"], "INFO": levels["INFO"], "WARN": levels["WARN"], "ERROR": levels["ERROR"]}
