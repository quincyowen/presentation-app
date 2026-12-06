import unittest
from clock_format import format_clock


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(format_clock(65), "1:05")
        self.assertEqual(format_clock(59.2), "1:00")
        self.assertEqual(format_clock(3661), "1:01:01")
        self.assertEqual(format_clock(5, True), "0:00:05")

    def test_edges(self):
        self.assertEqual(format_clock(-0.2), "-0:01")
        self.assertEqual(format_clock(0), "0:00")
        self.assertEqual(format_clock(-0.0), "0:00")


if __name__ == "__main__":
    unittest.main()
