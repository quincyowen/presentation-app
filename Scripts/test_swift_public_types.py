import unittest
from swift_public_types import public_types


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(public_types("public struct A {}\n// public enum B\npublic final class C {}"), ["A", "C"])
        self.assertEqual(public_types("  public enum D: Equatable {\n    public struct E {}\n}\npublic protocol F {}"), ["D", "E", "F"])

    def test_edges(self):
        self.assertEqual(public_types("struct Hidden {}\nenum Private {}"), [])
        self.assertEqual(public_types("public struct A {}\npublic struct A {}"), ["A"])


if __name__ == "__main__":
    unittest.main()
