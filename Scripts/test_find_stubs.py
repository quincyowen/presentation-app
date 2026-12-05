import os
import tempfile
import unittest
from find_stubs import find_stubs, MARKER


def write(root, rel, text):
    path = os.path.join(root, *rel.split("/"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


class FindStubsTests(unittest.TestCase):
    def test_finds_only_swift_stubs(self):
        with tempfile.TemporaryDirectory() as root:
            write(root, "Sources/A.swift", "import Foundation\n" + MARKER + ": replace\n")
            write(root, "Sources/B.swift", "import Foundation\n")
            write(root, "Tests/C.swift", MARKER)
            write(root, ".build/D.swift", MARKER)
            write(root, "notes.txt", MARKER)
            self.assertEqual(find_stubs(root), ["Sources/A.swift", "Tests/C.swift"])

    def test_empty_folder(self):
        with tempfile.TemporaryDirectory() as root:
            self.assertEqual(find_stubs(root), [])
            self.assertEqual(MARKER, "// Stub for the PC worker")


if __name__ == "__main__":
    unittest.main()
