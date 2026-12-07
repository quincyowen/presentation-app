import unittest
from mss_seconds import mss_seconds


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(mss_seconds("3:05"), 185)
        self.assertEqual(mss_seconds("12:00"), 720)
        self.assertEqual(mss_seconds("0:59"), 59)

    def test_edges(self):
        self.assertIsNone(mss_seconds("3:5"))
        self.assertIsNone(mss_seconds("3:60"))
        self.assertIsNone(mss_seconds(":30"))
        self.assertIsNone(mss_seconds("1:30:00"))


if __name__ == "__main__":
    unittest.main()
