import unittest
from csv_clean import clean_row


class CleanRowTests(unittest.TestCase):
    def test_spaces(self):
        self.assertEqual(clean_row(["  Amazing   Grace ", "G", " 72 "]), ["Amazing Grace", "G", "72"])
        self.assertEqual(clean_row(["a\tb\nc"]), ["a b c"])

    def test_empty_and_none(self):
        self.assertEqual(clean_row(["A", "", "  ", None]), ["A"])
        self.assertEqual(clean_row(["", "B"]), ["", "B"])
        self.assertEqual(clean_row([]), [])
        self.assertEqual(clean_row([5, 2.5]), ["5", "2.5"])


if __name__ == "__main__":
    unittest.main()
