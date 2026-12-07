def truncate_label(text, max_len):
    """Button label shortening (max_len >= 1). If len(text) <= max_len return text. Otherwise return the first max_len - 1 characters followed by "\u2026" (one ellipsis character), so the result has exactly max_len characters."""
    if len(text) <= max_len:
        return text
    else:
        return text[:max_len - 1] + "\u2026"
