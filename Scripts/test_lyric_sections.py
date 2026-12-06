import unittest
from lyric_sections import split_sections


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(split_sections("A\nB\n\n\nC  \n"), [["A", "B"], ["C"]])
        self.assertEqual(split_sections("  x\r\n"), [["  x"]])

    def test_edges(self):
        self.assertEqual(split_sections(""), [])
        self.assertEqual(split_sections("\n \n\t\n"), [])


if __name__ == "__main__":
    unittest.main()
