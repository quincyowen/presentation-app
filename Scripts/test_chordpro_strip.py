import unittest
from chordpro_strip import strip_chords


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(strip_chords("[G]Amazing [D/F#]grace"), "Amazing grace")
        self.assertEqual(strip_chords("How [Em]sweet  the [C]sound"), "How sweet the sound")

    def test_edges(self):
        self.assertEqual(strip_chords("[C]  [G]"), "")
        self.assertEqual(strip_chords("no chords"), "no chords")


if __name__ == "__main__":
    unittest.main()
