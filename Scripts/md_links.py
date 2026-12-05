import re

_LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")

def relative_links(text):
    """Return the targets found by _LINK.findall(text), in order, without duplicates.
    Skip targets that start with "http://", "https://", "mailto:" or "#".
    Cut each target at its first "#" (keep the part before it). Skip a target that is then empty."""
    links = _LINK.findall(text)
    seen = set()
    result = []
    for link in links:
        if (not link.startswith("http://") and
            not link.startswith("https://") and
            not link.startswith("mailto:") and
            not link.startswith("#")):
            target = link.split("#", 1)[0]
            if target and target not in seen:
                seen.add(target)
                result.append(target)
    return result
