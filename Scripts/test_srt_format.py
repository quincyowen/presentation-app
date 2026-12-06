import unittest
from srt_format import srt_timestamp


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(srt_timestamp(62.5), "00:01:02,500")
        self.assertEqual(srt_timestamp(3600), "01:00:00,000")
        self.assertEqual(srt_timestamp(0.0004), "00:00:00,000")

    def test_edges(self):
        self.assertEqual(srt_timestamp(-4), "00:00:00,000")
        self.assertEqual(srt_timestamp(100 * 3600 + 1.25), "100:00:01,250")


if __name__ == "__main__":
    unittest.main()
