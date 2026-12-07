import unittest
from ipv6_hostport import split_bracket_host


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(split_bracket_host("[::1]:8080"), ("::1", 8080))
        self.assertEqual(split_bracket_host("[fe80::2]"), ("fe80::2", None))

    def test_edges(self):
        self.assertIsNone(split_bracket_host("::1"))
        self.assertIsNone(split_bracket_host("[::1"))
        self.assertIsNone(split_bracket_host("[::1]:"))
        self.assertIsNone(split_bracket_host("[::1]x80"))


if __name__ == "__main__":
    unittest.main()
