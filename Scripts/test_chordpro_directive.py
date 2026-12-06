import unittest
from chordpro_directive import parse_directive


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(parse_directive("{title: Amazing Grace}"), ("title", "Amazing Grace"))
        self.assertEqual(parse_directive(" {Key:G} "), ("key", "G"))
        self.assertEqual(parse_directive("{comment: a: b}"), ("comment", "a: b"))

    def test_edges(self):
        self.assertEqual(parse_directive("{soc}"), ("soc", ""))
        self.assertIsNone(parse_directive("lyrics"))
        self.assertIsNone(parse_directive("{: x}"))


if __name__ == "__main__":
    unittest.main()
