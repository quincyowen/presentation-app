def split_bracket_host(text):
    """Parse a bracketed IPv6 address with an optional port. "[addr]:port" -> (addr, int(port)); "[addr]" -> (addr, None). Return None if text does not start with "[", has no "]", or the part after "]" is not empty and not ":" followed by digits."""
    if not text.startswith("["):
        return None

    end_index = text.find("]")
    if end_index == -1:
        return None

    addr = text[1:end_index]
    remainder = text[end_index + 1:].strip()

    if not remainder:
        return (addr, None)

    if remainder.startswith(":") and remainder[1:].isdigit():
        return (addr, int(remainder[1:]))

    return None
