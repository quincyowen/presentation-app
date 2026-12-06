def note_name(number):
    """MIDI note number (0-127) to a name with sharps and octave, where 60 is "C4": names C C# D D# E F F# G G# A A# B, octave = number // 12 - 1. Return None outside 0-127 or for non-int input."""
    if not isinstance(number, int) or not 0 <= number <= 127:
        return None
    
    notes = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    octave = number // 12 - 1
    note = notes[number % 12]
    
    return f"{note}{octave}"
