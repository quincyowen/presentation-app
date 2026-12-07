import unittest
from bible_format import bible_format


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(bible_format("XMLBIBLE", "BIBLEBOOK"), "zefania")
        self.assertEqual(bible_format("osis", "osisText"), "osis")
        self.assertEqual(bible_format("bible", "testament"), "beblia")
        self.assertEqual(bible_format("Bible", "B"), "opensong")

    def test_edges(self):
        self.assertIsNone(bible_format("bible", "book"))
        self.assertIsNone(bible_format("html", "body"))
        self.assertEqual(bible_format("XmlBible", ""), "zefania")


if __name__ == "__main__":
    unittest.main()
