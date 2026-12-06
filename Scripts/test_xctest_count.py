import unittest
from xctest_count import count_tests


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(count_tests("    func testA() {\n    func helper() {\n    // func testB() {"), 1)
        self.assertEqual(count_tests("func testOne() {}\n  @MainActor func testTwo() async {}\nfunc testThree () {}"), 3)

    def test_edges(self):
        self.assertEqual(count_tests("func testWith(arg: Int) {}"), 0)
        self.assertEqual(count_tests(""), 0)


if __name__ == "__main__":
    unittest.main()
