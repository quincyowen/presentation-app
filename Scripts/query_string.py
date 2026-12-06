import urllib.parse

def build_query(params):
    """Build a URL query string from a dict, keys sorted. Skip None values. True/False become "true"/"false". Lists add one key=value pair per element. Encode keys and values with urllib.parse.quote(str(v), safe=""). Join pairs with "&". Return "" for no pairs (no leading "?")."""
    query_pairs = []
    for key, value in sorted(params.items()):
        if value is None:
            continue
        if isinstance(value, bool):
            value = str(value).lower()
        elif isinstance(value, list):
            for item in value:
                query_pairs.append(f"{urllib.parse.quote(str(key), safe='')}={urllib.parse.quote(str(item), safe='')}")
            continue
        query_pairs.append(f"{urllib.parse.quote(str(key), safe='')}={urllib.parse.quote(str(value), safe='')}")
    return "&".join(query_pairs)
