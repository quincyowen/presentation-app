import unittest
from section_abbrev import section_abbrev


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(section_abbrev("Verse 2"), "V2")
        self.assertEqual(section_abbrev("Pre-Chorus 1"), "PC1")

    def test_edges(self):
        self.assertEqual(section_abbrev("chorus"), "C")
        self.assertEqual(section_abbrev("Bridge  10"), "B10")
        self.assertEqual(section_abbrev("Tag"), "T")


if __name__ == "__main__":
    unittest.main()
