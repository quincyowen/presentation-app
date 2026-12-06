import re

def failed_tests(text):
    """From XCTest output return the failing tests as "Class.testName", in order, without duplicates. A failing line contains "Test Case '-[Module.Class testName]' failed" (match with the regex r"Test Case '-\[[\w.]*?(\w+) (\w+)\]' failed")."""
    pattern = re.compile(r"Test Case '-\[[\w.]*?(\w+) (\w+)\]' failed")
    matches = pattern.findall(text)
    return list(dict.fromkeys([f"{cls}.{test}" for cls, test in matches]))
