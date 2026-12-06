import unittest
from dedupe_titles import dedupe


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(dedupe(["Amazing Grace", "amazing grace!", "Holy", "  "]), ["Amazing Grace", "Holy"])
        self.assertEqual(dedupe(["10,000 Reasons", "10000 reasons", "Way Maker"]), ["10,000 Reasons", "Way Maker"])

    def test_edges(self):
        self.assertEqual(dedupe([]), [])
        self.assertEqual(dedupe(["!!", "?"]), [])


if __name__ == "__main__":
    unittest.main()
