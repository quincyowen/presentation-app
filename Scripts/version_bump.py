def bump(version, part):
    """Bump a "MAJOR.MINOR.PATCH" version (an optional leading "v" is kept in the result). part is "major", "minor" or "patch": major+1 resets minor and patch to 0; minor+1 resets patch. Raise ValueError for a bad version (not exactly 3 non-negative integer parts) or an unknown part."""
    if version.startswith("v"):
        prefix = "v"
        version = version[1:]
    else:
        prefix = ""

    parts = version.split(".")
    if len(parts) != 3 or not all(part.isdigit() for part in parts):
        raise ValueError("Invalid version format")

    major, minor, patch = map(int, parts)

    if part == "major":
        major += 1
        minor = 0
        patch = 0
    elif part == "minor":
        minor += 1
        patch = 0
    elif part == "patch":
        patch += 1
    else:
        raise ValueError("Unknown part")

    return f"{prefix}{major}.{minor}.{patch}"
