import unittest
from version_bump import bump


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(bump("1.2.3", "minor"), "1.3.0")
        self.assertEqual(bump("v1.9.9", "major"), "v2.0.0")
        self.assertEqual(bump("0.0.9", "patch"), "0.0.10")

    def test_edges(self):
        with self.assertRaises(ValueError):
            bump("1.2", "patch")
        with self.assertRaises(ValueError):
            bump("1.2.3", "build")


if __name__ == "__main__":
    unittest.main()
