def srt_timestamp(seconds):
    """Format seconds (int or float, negative counts as 0) as "HH:MM:SS,mmm". ms = round(seconds * 1000) as an int; hours have at least 2 digits."""
    if seconds < 0:
        seconds = 0
    hours = int(seconds // 3600)
    minutes = int((seconds % 3600) // 60)
    secs = int(seconds % 60)
    ms = int(round((seconds % 1) * 1000))
    return f"{hours:02}:{minutes:02}:{secs:02},{ms:03}"
