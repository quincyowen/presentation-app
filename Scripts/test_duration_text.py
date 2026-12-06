import unittest
from duration_text import duration_text


class DurationTests(unittest.TestCase):
    def test_minutes(self):
        self.assertEqual(duration_text(0), "0:00")
        self.assertEqual(duration_text(59), "0:59")
        self.assertEqual(duration_text(60), "1:00")
        self.assertEqual(duration_text(605.9), "10:05")

    def test_hours_and_negative(self):
        self.assertEqual(duration_text(3600), "1:00:00")
        self.assertEqual(duration_text(3725), "1:02:05")
        self.assertEqual(duration_text(-5), "0:00")


if __name__ == "__main__":
    unittest.main()
