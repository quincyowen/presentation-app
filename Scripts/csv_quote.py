def csv_quote(field):
    """Quote one CSV field for a setlist export. If field contains a comma, a double quote, or a newline, double every double quote inside it and wrap the whole field in double quotes. Otherwise return it unchanged."""
    if any(char in field for char in ',\n"'):
        return '"' + field.replace('"', '""') + '"'
    return field
