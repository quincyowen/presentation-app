import re

def dedupe(titles):
    """Remove duplicate song titles, keeping the first spelling and the order. Two titles are the same when, after lowercasing, removing every character that is not a letter, digit or space, collapsing spaces and stripping, they are equal. Titles that become empty are dropped."""
    seen = set()
    result = []
    for title in titles:
        cleaned_title = re.sub(r'[^a-z0-9\s]', '', title.lower()).strip()
        if cleaned_title and cleaned_title not in seen:
            seen.add(cleaned_title)
            result.append(title)
    return result
