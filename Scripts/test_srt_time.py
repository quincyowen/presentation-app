import unittest
from srt_time import srt_seconds


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertAlmostEqual(srt_seconds("00:01:02,500"), 62.5)
        self.assertAlmostEqual(srt_seconds("1:00:00.000"), 3600.0)
        self.assertAlmostEqual(srt_seconds("10:00:00,001"), 36000.001)

    def test_edges(self):
        self.assertIsNone(srt_seconds("00:61"))
        self.assertIsNone(srt_seconds("00:01:02,50"))
        self.assertIsNone(srt_seconds("ab:cd:ef,ghi"))


if __name__ == "__main__":
    unittest.main()
