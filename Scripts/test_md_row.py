import unittest
from md_row import md_row


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(md_row(["a", "b"]), "| a | b |")
        self.assertEqual(md_row(["Song", "Key", "BPM"]), "| Song | Key | BPM |")

    def test_edges(self):
        self.assertEqual(md_row(["Song"]), "| Song |")
        self.assertEqual(md_row([]), "| |")


if __name__ == "__main__":
    unittest.main()
