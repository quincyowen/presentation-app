def path_of(line):
    """s = line.rstrip(). If s starts with exactly two spaces then "/" (not three spaces) and ends with ":", return s[2:-1]. Else None."""
    s = line.rstrip()
    if s.startswith('  /') and s.endswith(':'):
        return s[2:-1]
    return None

def method_of(line):
    """s = line.rstrip(). If s starts with exactly four spaces (not five), ends with ":", and s[4:-1] is one of get, put, post, delete, patch, return it upper-case. Else None."""
    s = line.rstrip()
    if s.startswith('    ') and s.endswith(':'):
        method = s[4:-1]
        if method in ['get', 'put', 'post', 'delete', 'patch']:
            return method.upper()
    return None
