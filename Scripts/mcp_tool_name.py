import re

def valid_tool_name(name):
    """True when name is a valid MCP tool name for this app: 1-64 characters, starts with a lowercase letter, then only lowercase letters, digits and "_", no "__" (double underscore) anywhere and not ending with "_". False otherwise (also for non-strings)."""
    if not isinstance(name, str):
        return False
    if not (1 <= len(name) <= 64):
        return False
    if not re.match(r'^[a-z][a-z0-9_]*$', name):
        return False
    if '__' in name:
        return False
    if name.endswith('_'):
        return False
    return True
