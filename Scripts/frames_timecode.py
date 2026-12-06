def frames_to_timecode(frames, fps):
    """Convert a frame count (negative counts as 0) to non-drop timecode "HH:MM:SS:FF" at an integer fps >= 1. Hours may exceed 99 (at least 2 digits). Raise ValueError when fps < 1."""
    if fps < 1:
        raise ValueError("fps must be at least 1")
    if frames < 0:
        frames = 0

    hours = frames // (3600 * fps)
    frames %= 3600 * fps
    minutes = frames // (60 * fps)
    frames %= 60 * fps
    seconds = frames // fps
    frames %= fps

    return f"{hours:02d}:{minutes:02d}:{seconds:02d}:{frames:02d}"
