import unittest
from midi_note_name import note_name


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(note_name(60), "C4")
        self.assertEqual(note_name(61), "C#4")
        self.assertEqual(note_name(69), "A4")
        self.assertEqual(note_name(127), "G9")

    def test_edges(self):
        self.assertEqual(note_name(0), "C-1")
        self.assertIsNone(note_name(128))
        self.assertIsNone(note_name(-1))
        self.assertIsNone(note_name(60.0))


if __name__ == "__main__":
    unittest.main()
