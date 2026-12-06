def missing_required(schema, args):
    """For an MCP tool input schema (a JSON-schema dict) and an args dict, return the sorted list of names in schema.get("required", []) that are missing from args or whose value is None or a string that is empty after strip()."""
    required = schema.get("required", [])
    missing = []
    for key in required:
        if key not in args or args[key] is None or (isinstance(args[key], str) and args[key].strip() == ""):
            missing.append(key)
    return sorted(missing)
