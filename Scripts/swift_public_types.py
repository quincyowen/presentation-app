import re

def public_types(source):
    """List the type names declared public in Swift source text: every match of r"\bpublic\s+(?:final\s+)?(struct|enum|class|protocol|actor)\s+(\w+)" gives the second group. Ignore lines whose stripped text starts with "//". Return names in order without duplicates."""
    pattern = re.compile(r"\bpublic\s+(?:final\s+)?(struct|enum|class|protocol|actor)\s+(\w+)")
    seen = set()
    result = []
    
    for line in source.splitlines():
        if not line.strip().startswith("//"):
            for match in pattern.findall(line):
                type_name = match[1]
                if type_name not in seen:
                    seen.add(type_name)
                    result.append(type_name)
    
    return result
