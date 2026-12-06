import unittest
from slugify import slug


class SlugTests(unittest.TestCase):
    def test_basic(self):
        self.assertEqual(slug("Amazing Grace"), "amazing-grace")
        self.assertEqual(slug("  10,000 Reasons (Bless the Lord)! "), "10-000-reasons-bless-the-lord")
        self.assertEqual(slug("A__B"), "a-b")

    def test_edges(self):
        self.assertEqual(slug(""), "")
        self.assertEqual(slug("!!!"), "")
        self.assertEqual(slug("Café"), "caf")


if __name__ == "__main__":
    unittest.main()
