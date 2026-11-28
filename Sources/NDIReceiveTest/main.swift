import CNDI
import Foundation

var seconds = 600
var sourceA = "Main"
var sourceB = "Lower third"
var jsonPath: String?
var latencyOutput: String?
var args = Array(CommandLine.arguments.dropFirst())
var index = 0
while index < args.count {
    let arg = args[index]
    index += 1
    switch arg {
    case "--seconds":
        if index < args.count { seconds = Int(args[index]) ?? seconds; index += 1 }
    case "--sources":
        if index < args.count {
            let parts = args[index].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count >= 2 {
                sourceA = parts[0]
                sourceB = parts[1]
            }
            index += 1
        }
    case "--json":
        if index < args.count { jsonPath = args[index]; index += 1 }
    case "--latency":
        if index < args.count { latencyOutput = args[index]; index += 1 }
    default:
        break
    }
}

if let latencyOutput {
    let code: Int32 = latencyOutput.withCString { query in
        if let jsonPath {
            return jsonPath.withCString { pointer in
                pa_ndi_latency_probe(query, Int32(seconds), pointer)
            }
        }
        return pa_ndi_latency_probe(query, Int32(seconds), nil)
    }
    exit(code)
}

let code: Int32 = sourceA.withCString { pointerA in
    sourceB.withCString { pointerB in
        if let jsonPath {
            return jsonPath.withCString { pointerJSON in
                var request = PAReceiveTestRequest(source_a: pointerA, source_b: pointerB, seconds: Int32(seconds), json_path: pointerJSON)
                return pa_ndi_receive_test(&request)
            }
        }
        var request = PAReceiveTestRequest(source_a: pointerA, source_b: pointerB, seconds: Int32(seconds), json_path: nil)
        return pa_ndi_receive_test(&request)
    }
}
exit(code)
