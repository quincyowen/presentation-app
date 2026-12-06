import re

def slug(text):
    """Lower-case text. Replace every character that is not an ASCII letter or ASCII digit (ch.isascii() and ch.isalnum()) with "-". Collapse runs of "-" into one. Strip "-" from both ends. Return the result."""
    text = text.lower()
    text = re.sub(r'[^a-z0-9]', '-', text)
    text = re.sub(r'-+', '-', text)
    text = text.strip('-')
    return text
