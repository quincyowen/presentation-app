import unittest
from json_pointer import pointer_get


class Tests(unittest.TestCase):
    def test_main(self):
        doc = {"a": [{"b": 1}], "x/y": 2, "m~n": 3}
        self.assertEqual(pointer_get(doc, "/a/0/b"), 1)
        self.assertEqual(pointer_get(doc, "/x~1y"), 2)
        self.assertEqual(pointer_get(doc, "/m~0n"), 3)
        self.assertIs(pointer_get(doc, ""), doc)

    def test_edges(self):
        doc = {"a": [], "s": "text"}
        self.assertIsNone(pointer_get(doc, "/a/0"))
        self.assertIsNone(pointer_get(doc, "/a/-1"))
        self.assertIsNone(pointer_get(doc, "/s/0"))
        self.assertIsNone(pointer_get(doc, "a"))
        self.assertIsNone(pointer_get(doc, "/missing"))


if __name__ == "__main__":
    unittest.main()
