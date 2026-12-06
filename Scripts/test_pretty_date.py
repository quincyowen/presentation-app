import unittest
from pretty_date import pretty_date


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(pretty_date("2026-12-06T09:00:00Z"), "Sun, Dec 6, 2026")
        self.assertEqual(pretty_date("2027-01-01"), "Fri, Jan 1, 2027")

    def test_edges(self):
        self.assertIsNone(pretty_date("2026-02-30"))
        self.assertIsNone(pretty_date("tomorrow"))


if __name__ == "__main__":
    unittest.main()
