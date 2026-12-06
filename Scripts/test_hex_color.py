import unittest
from hex_color import hex_to_rgb


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(hex_to_rgb("#FF8800"), (255, 136, 0))
        self.assertEqual(hex_to_rgb("0f8"), (0, 255, 136))
        self.assertEqual(hex_to_rgb(" #abcdef "), (171, 205, 239))

    def test_edges(self):
        self.assertIsNone(hex_to_rgb("#GG0000"))
        self.assertIsNone(hex_to_rgb("#12345"))
        self.assertIsNone(hex_to_rgb(""))


if __name__ == "__main__":
    unittest.main()
