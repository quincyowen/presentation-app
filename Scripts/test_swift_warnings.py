import unittest
from swift_warnings import unique_warnings


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(unique_warnings("a.swift:3:5: warning: unused\na.swift:3:9: warning: unused\nb.swift:1:1: error: x"), 1)
        self.assertEqual(unique_warnings("a.swift:3:5: warning: unused\na.swift:4:5: warning: unused\na.swift:3:5: warning: other"), 3)

    def test_edges(self):
        self.assertEqual(unique_warnings(""), 0)
        self.assertEqual(unique_warnings("warning: no location"), 0)


if __name__ == "__main__":
    unittest.main()
