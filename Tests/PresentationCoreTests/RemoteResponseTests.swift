import XCTest
@testable import PresentationCore

final class RemoteResponseTests: XCTestCase {
    func testGoodAnswers() {
        XCTAssertEqual(RemoteResponse.decode(status: 200, data: Data(#"{"liveIndex":3}"#.utf8)), .success(["liveIndex": 3]))
        XCTAssertEqual(RemoteResponse.decode(status: 204, data: Data()), .success([:]))
        XCTAssertEqual(RemoteResponse.decode(status: 200, data: Data("not json".utf8)), .failure(.badResponse))
    }

    func testErrorAnswers() {
        XCTAssertEqual(RemoteResponse.decode(status: 401, data: Data()), .failure(.unauthorized))
        XCTAssertEqual(RemoteResponse.decode(status: 403, data: Data(#"{"error":"no"}"#.utf8)), .failure(.unauthorized))
        XCTAssertEqual(RemoteResponse.decode(status: 404, data: Data(#"{"error":"No section named X"}"#.utf8)), .failure(.http(404, "No section named X")))
        XCTAssertEqual(RemoteResponse.decode(status: 500, data: Data("oops".utf8)), .failure(.http(500, "HTTP 500")))
    }
}
