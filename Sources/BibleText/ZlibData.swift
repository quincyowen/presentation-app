import CZLib
import Foundation

enum ZlibData {
    static func decompress(_ data: Data) throws -> Data {
        let result = data.withUnsafeBytes { buffer -> CZLibBytes in
            guard let pointer = buffer.bindMemory(to: UInt8.self).baseAddress else {
                return CZLibBytes(data: nil, count: 0, status: 1)
            }
            return czlib_decompress(pointer, buffer.count)
        }
        defer {
            if let pointer = result.data {
                czlib_free(pointer)
            }
        }
        guard result.status == 0, let pointer = result.data else {
            throw ScriptureError.unreadable
        }
        return Data(bytes: pointer, count: result.count)
    }
}
