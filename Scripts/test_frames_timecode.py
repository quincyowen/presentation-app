import unittest
from frames_timecode import frames_to_timecode


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(frames_to_timecode(108012, 30), "01:00:00:12")
        self.assertEqual(frames_to_timecode(50, 25), "00:00:02:00")
        self.assertEqual(frames_to_timecode(-5, 25), "00:00:00:00")

    def test_edges(self):
        self.assertEqual(frames_to_timecode(100 * 3600 * 24, 24), "100:00:00:00")
        with self.assertRaises(ValueError):
            frames_to_timecode(10, 0)


if __name__ == "__main__":
    unittest.main()
