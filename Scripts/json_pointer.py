import re

def pointer_get(doc, pointer):
    """Look up a JSON Pointer (RFC 6901) in nested dicts/lists. "" returns doc. Otherwise pointer must start with "/"; split the rest on "/", unescape "~1" to "/" then "~0" to "~". For a list the token must be a non-negative integer index in range. Return the value, or None when anything is missing or invalid."""
    if pointer == "":
        return doc
    if not pointer.startswith("/"):
        return None
    tokens = pointer.lstrip("/").split("/")
    tokens = [re.sub(r"~1", "/", token) for token in tokens]
    tokens = [re.sub(r"~0", "~", token) for token in tokens]
    current = doc
    for token in tokens:
        if isinstance(current, dict) and token in current:
            current = current[token]
        elif isinstance(current, list) and token.isdigit() and 0 <= int(token) < len(current):
            current = current[int(token)]
        else:
            return None
    return current
