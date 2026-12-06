import re

def hex_to_rgb(text):
    """Convert "#RRGGBB" or "#RGB" (the "#" is optional, any case, surrounding spaces ignored) to a tuple of three ints 0-255. "#RGB" doubles each digit. Return None for anything else."""
    text = text.strip().lower()
    if text.startswith('#'):
        text = text[1:]
    if len(text) == 3:
        text = ''.join([c*2 for c in text])
    if len(text) != 6 or not re.match(r'^[0-9a-f]{6}$', text):
        return None
    return tuple(int(text[i:i+2], 16) for i in (0, 2, 4))
