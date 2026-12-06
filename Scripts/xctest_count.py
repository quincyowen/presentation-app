import re

def count_tests(source):
    """Count XCTest methods in Swift source: lines whose stripped text matches r"^func test\w*\s*\(\s*\)" (an optional leading "@MainActor " is allowed). Lines starting with "//" do not count."""
    pattern = re.compile(r"^(?:@MainActor\s+)?func test\w*\s*\(\s*\)", re.UNICODE)
    count = 0
    for line in source.splitlines():
        stripped_line = line.strip()
        if not stripped_line.startswith("//") and pattern.match(stripped_line):
            count += 1
    return count
