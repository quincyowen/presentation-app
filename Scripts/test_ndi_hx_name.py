import unittest
from ndi_hx_name import ndi_hx_name


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(ndi_hx_name("Main"), "Main HX3")
        self.assertEqual(ndi_hx_name(" Stage Left "), "Stage Left HX3")

    def test_edges(self):
        self.assertEqual(ndi_hx_name("Main HX3"), "Main HX3")
        self.assertEqual(ndi_hx_name("main hx3 "), "main hx3")
        self.assertEqual(ndi_hx_name("HX3"), "HX3 HX3")


if __name__ == "__main__":
    unittest.main()
