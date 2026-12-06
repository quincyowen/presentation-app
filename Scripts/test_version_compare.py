import unittest
from version_compare import compare_versions


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(compare_versions("1.2.10", "1.2.9"), 1)
        self.assertEqual(compare_versions("v2.0", "2.0.0"), 0)
        self.assertEqual(compare_versions("1.0", "1.0.1"), -1)

    def test_edges(self):
        with self.assertRaises(ValueError):
            compare_versions("1.x", "1.0")
        with self.assertRaises(ValueError):
            compare_versions("1..2", "1.0")


if __name__ == "__main__":
    unittest.main()
