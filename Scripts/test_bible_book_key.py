import unittest
from bible_book_key import book_key


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(book_key("1 John"), "1john")
        self.assertEqual(book_key("Song of Songs"), "songofsongs")

    def test_edges(self):
        self.assertEqual(book_key("Gen."), "gen")
        self.assertEqual(book_key("St. John's"), "stjohn's")


if __name__ == "__main__":
    unittest.main()
