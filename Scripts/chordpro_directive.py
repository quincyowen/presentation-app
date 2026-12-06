def parse_directive(line):
    """Parse a ChordPro directive like "{title: Amazing Grace}". The stripped line must start with "{" and end with "}". Inside, the name is the text before the first ":" (stripped, lowercased) and the value the text after it (stripped); with no ":" the value is "". Return (name, value), or None when it is not a directive or the name is empty."""
    line = line.strip()
    if line.startswith("{") and line.endswith("}"):
        line = line[1:-1]
        parts = line.split(":", 1)
        if len(parts) == 2:
            name = parts[0].strip().lower()
            value = parts[1].strip()
            if name:
                return (name, value)
        elif len(parts) == 1:
            name = parts[0].strip().lower()
            if name:
                return (name, "")
    return None
