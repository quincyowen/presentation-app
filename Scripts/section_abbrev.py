def section_abbrev(name):
    """Short song-section label. Split name on spaces and hyphens. Join the uppercased first letter of each alphabetic word, then append each all-digit word as is. Ignore empty pieces."""
    import re
    pieces = re.split(r'[\s-]+', name)
    result = ''.join(piece[0].upper() if piece.isalpha() else piece for piece in pieces if piece)
    return result
