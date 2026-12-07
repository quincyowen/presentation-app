def book_key(name):
    """Make a lookup key for a Bible book name: lowercase it and remove every space and period. Nothing else changes."""
    return name.lower().replace(" ", "").replace(".", "")
