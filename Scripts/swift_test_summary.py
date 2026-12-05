import re

def summary(text: str):
    """Return (executed, failures) as ints from the LAST line of `text` that matches
    the regex r"Executed (\d+) tests?, with (\d+) failures?". Return None when no line matches."""
    pattern = re.compile(r"Executed (\d+) tests?, with (\d+) failures?")
    last_match = None
    for line in text.splitlines():
        match = pattern.search(line)
        if match:
            last_match = match
    if last_match:
        executed = int(last_match.group(1))
        failures = int(last_match.group(2))
        return (executed, failures)
    return None

def is_green(text: str, min_tests: int) -> bool:
    """True when summary(text) is not None, failures == 0 and executed >= min_tests."""
    result = summary(text)
    if result is not None:
        executed, failures = result
        return failures == 0 and executed >= min_tests
    return False
