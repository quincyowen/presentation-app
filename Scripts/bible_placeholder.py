def is_placeholder_verse(text):
    """Bible imports mark missing verses with asterisks. Return True when text, after stripping whitespace, is empty or made only of "*" characters; otherwise False."""
    stripped_text = text.strip()
    return stripped_text == "" or stripped_text.replace("*", "") == ""
