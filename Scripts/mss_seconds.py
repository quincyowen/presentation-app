import re

def mss_seconds(text):
    """Song length "M:SS" to seconds. Minutes are 1+ ASCII digits, seconds are exactly 2 ASCII digits and at most 59. Return minutes * 60 + seconds, or None for any other input."""
    match = re.match(r'^(\d+):(\d{2})$', text)
    if match:
        minutes = int(match.group(1))
        seconds = int(match.group(2))
        if 0 <= seconds <= 59:
            return minutes * 60 + seconds
    return None
