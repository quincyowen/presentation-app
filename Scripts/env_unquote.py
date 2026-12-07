def env_unquote(value):
    """env value cleanup. If value has length >= 2 and starts and ends with the same quote character (' or "), return the text between them. Otherwise return value unchanged. Do not strip whitespace."""
    if len(value) >= 2 and value[0] == value[-1] and value[0] in ("'", '"'):
        return value[1:-1]
    return value
