import unittest
from label_ellipsis import truncate_label


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(truncate_label("Announcements", 6), "Annou\u2026")
        self.assertEqual(truncate_label("abc", 1), "\u2026")

    def test_edges(self):
        self.assertEqual(truncate_label("Welcome", 10), "Welcome")
        self.assertEqual(truncate_label("Welcome", 7), "Welcome")
        self.assertEqual(len(truncate_label("Benediction", 8)), 8)


if __name__ == "__main__":
    unittest.main()
