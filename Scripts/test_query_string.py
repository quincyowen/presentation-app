import unittest
from query_string import build_query


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(build_query({"b": "a b", "a": True, "z": None}), "a=true&b=a%20b")
        self.assertEqual(build_query({"t": [1, 2], "f": False}), "f=false&t=1&t=2")

    def test_edges(self):
        self.assertEqual(build_query({}), "")
        self.assertEqual(build_query({"q": "a/b&c"}), "q=a%2Fb%26c")


if __name__ == "__main__":
    unittest.main()
