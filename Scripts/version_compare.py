def compare_versions(a, b):
    """Compare dotted version strings like "1.2.10" and "v1.2.9". A leading "v" or "V" is ignored. Split on "."; missing parts count as 0; parts compare as integers. Return -1, 0 or 1. Raise ValueError when a part is not a non-negative integer."""
    def normalize_version(version):
        if version.startswith(('v', 'V')):
            version = version[1:]
        return [int(part) for part in version.split('.')]

    def compare_parts(parts1, parts2):
        len1, len2 = len(parts1), len(parts2)
        for i in range(max(len1, len2)):
            part1 = parts1[i] if i < len1 else 0
            part2 = parts2[i] if i < len2 else 0
            if part1 < part2:
                return -1
            elif part1 > part2:
                return 1
        return 0

    parts1 = normalize_version(a)
    parts2 = normalize_version(b)
    return compare_parts(parts1, parts2)
