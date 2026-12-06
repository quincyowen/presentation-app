import unittest
from log_levels import count_levels


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(count_levels("[INFO] a\n[error] b\nplain\n[Warning] c"), {"DEBUG": 0, "INFO": 1, "WARN": 1, "ERROR": 1})
        self.assertEqual(count_levels("x [ERROR] then [INFO]\n[warn] y"), {"DEBUG": 0, "INFO": 0, "WARN": 1, "ERROR": 1})

    def test_edges(self):
        self.assertEqual(count_levels(""), {"DEBUG": 0, "INFO": 0, "WARN": 0, "ERROR": 0})
        self.assertEqual(count_levels("INFO without brackets"), {"DEBUG": 0, "INFO": 0, "WARN": 0, "ERROR": 0})


if __name__ == "__main__":
    unittest.main()
