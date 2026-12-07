import unittest
from balance_lines import balance_two_lines


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(balance_two_lines(["how great is our", "God"]), ["how great is", "our God"])
        self.assertEqual(balance_two_lines(["a b c", "d"]), ["a b", "c d"])

    def test_edges(self):
        self.assertEqual(balance_two_lines(["a b", "c"]), ["a b", "c"])
        self.assertEqual(balance_two_lines(["a b c", "d e"]), ["a b c", "d e"])
        self.assertEqual(balance_two_lines(["a b c", "d", "e"]), ["a b c", "d", "e"])


if __name__ == "__main__":
    unittest.main()
