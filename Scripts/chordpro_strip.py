import re

def strip_chords(line):
    """Remove ChordPro inline chords: every "[...]" group with no "[" or "]" inside. Then collapse runs of spaces into one space and strip the ends."""
    # Remove chordpro chords
    line = re.sub(r'\[[^\[\]]*\]', '', line)
    # Collapse runs of spaces into one space
    line = re.sub(r'\s+', ' ', line)
    # Strip the ends
    line = line.strip()
    return line
