import unittest
from csv_quote import csv_quote


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(csv_quote("Holy, Holy"), '"Holy, Holy"')
        self.assertEqual(csv_quote('Say "Amen"'), '"Say ""Amen"""')
        self.assertEqual(csv_quote("a\nb"), '"a\nb"')

    def test_edges(self):
        self.assertEqual(csv_quote("Amazing Grace"), "Amazing Grace")
        self.assertEqual(csv_quote(""), "")


if __name__ == "__main__":
    unittest.main()
