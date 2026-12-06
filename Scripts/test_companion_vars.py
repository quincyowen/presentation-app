import unittest
from companion_vars import expand_variables


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(expand_variables("Next: $(pa:next_title)", {"pa:next_title": "Holy"}), "Next: Holy")
        self.assertEqual(expand_variables("$(pa:t1)/$(pa:t2)", {"pa:t1": 5, "pa:t2": "x"}), "5/x")

    def test_edges(self):
        self.assertEqual(expand_variables("$(pa:x)", {}), "$(pa:x)")
        self.assertEqual(expand_variables("$(nocolon) $ (pa:x)", {"pa:x": "y"}), "$(nocolon) $ (pa:x)")


if __name__ == "__main__":
    unittest.main()
