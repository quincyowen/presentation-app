import unittest
from osc_address import is_osc_address


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertTrue(is_osc_address("/presentation/next"))
        self.assertTrue(is_osc_address("/timer/1/start"))
        self.assertTrue(is_osc_address("/a.b_c-d"))

    def test_edges(self):
        self.assertFalse(is_osc_address("/a//b"))
        self.assertFalse(is_osc_address("/"))
        self.assertFalse(is_osc_address("presentation/next"))
        self.assertFalse(is_osc_address("/a/b/"))
        self.assertFalse(is_osc_address("/a b"))


if __name__ == "__main__":
    unittest.main()
