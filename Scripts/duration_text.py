def duration_text(seconds):
    """s = max(0, int(seconds)). h = s // 3600, m = (s % 3600) // 60, sec = s % 60. If h > 0 return "%d:%02d:%02d" % (h, m, sec). Otherwise return "%d:%02d" % (m, sec)."""
    s = max(0, int(seconds))
    h = s // 3600
    m = (s % 3600) // 60
    sec = s % 60
    if h > 0:
        return "%d:%02d:%02d" % (h, m, sec)
    else:
        return "%d:%02d" % (m, sec)
