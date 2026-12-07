import unittest
from bible_placeholder import is_placeholder_verse


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertTrue(is_placeholder_verse("***"))
        self.assertTrue(is_placeholder_verse(" * "))
        self.assertTrue(is_placeholder_verse(""))

    def test_edges(self):
        self.assertIs(is_placeholder_verse("In the beginning *"), False)
        self.assertIs(is_placeholder_verse("**a**"), False)


if __name__ == "__main__":
    unittest.main()
