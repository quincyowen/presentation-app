import unittest
from mcp_arg_check import missing_required


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(missing_required({"required": ["title", "key"]}, {"title": " "}), ["key", "title"])
        self.assertEqual(missing_required({"required": ["b", "a"]}, {"a": None, "b": 0}), ["a"])

    def test_edges(self):
        self.assertEqual(missing_required({}, {}), [])
        self.assertEqual(missing_required({"required": ["x"]}, {"x": False}), [])


if __name__ == "__main__":
    unittest.main()
