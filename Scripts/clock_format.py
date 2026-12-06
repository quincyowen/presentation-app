import math

def format_clock(seconds, show_hours=False):
    """Format a countdown/clock value. n = int(abs(seconds)) rounded UP for fractions (math.ceil of abs). With show_hours or n >= 3600 write "H:MM:SS", else "M:SS". Prefix "-" when seconds < 0 and n > 0."""
    n = math.ceil(abs(seconds))
    negative = seconds < 0 and n > 0

    if show_hours or n >= 3600:
        hours = n // 3600
        minutes = (n % 3600) // 60
        seconds = n % 60
        return f"{'-' if negative else ''}{hours}:{minutes:02}:{seconds:02}"
    else:
        minutes = n // 60
        seconds = n % 60
        return f"{'-' if negative else ''}{minutes}:{seconds:02}"
