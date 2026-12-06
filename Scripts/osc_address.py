import re

def is_osc_address(s):
    """True when s is a valid OSC address: starts with "/", does not end with "/" ("/" alone is invalid), has no empty parts between slashes, and every part uses only letters, digits, "_", "-" and ".". False otherwise."""
    if not s.startswith("/") or s.endswith("/") or s == "/":
        return False
    parts = s[1:].split("/")
    if any(not part for part in parts):
        return False
    pattern = re.compile(r"^[a-zA-Z0-9_\-\.]+$")
    return all(pattern.match(part) for part in parts)
