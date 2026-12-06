import unittest
from contrast_ratio import contrast_ratio


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(contrast_ratio((0, 0, 0), (255, 255, 255)), 21.0)
        self.assertEqual(contrast_ratio((255, 255, 255), (0, 0, 0)), 21.0)

    def test_edges(self):
        self.assertEqual(contrast_ratio((10, 20, 30), (10, 20, 30)), 1.0)
        self.assertEqual(contrast_ratio((255, 0, 0), (255, 255, 255)), 4.0)


if __name__ == "__main__":
    unittest.main()
