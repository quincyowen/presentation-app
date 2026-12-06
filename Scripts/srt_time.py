import re

def srt_seconds(ts):
    """ts like "01:02:03,450" (hours:minutes:seconds,milliseconds; "." is also accepted instead of ","). Return the total seconds as a float. Return None when ts does not have exactly that shape (two-digit minutes and seconds, 1+ digit hours, exactly 3 millisecond digits)."""
    match = re.match(r'^(\d+):([0-5]?\d):([0-5]?\d)[,.](\d{3})$', ts)
    if match:
        hours, minutes, seconds, milliseconds = map(int, match.groups())
        return hours * 3600 + minutes * 60 + seconds + milliseconds / 1000.0
    return None
