import Foundation

/// A small JSON value that is Equatable, so API requests built in the core can be compared in tests.
public enum JSONValue: Equatable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    public var string: String? { if case .string(let value) = self { return value } else { return nil } }
    public var bool: Bool? { if case .bool(let value) = self { return value } else { return nil } }
    public var double: Double? { if case .number(let value) = self { return value } else { return nil } }
    public var array: [JSONValue]? { if case .array(let value) = self { return value } else { return nil } }
    public var object: [String: JSONValue]? { if case .object(let value) = self { return value } else { return nil } }

    /// A number with no fractional part, as an Int.
    public var int: Int? {
        guard case .number(let value) = self, value == value.rounded(), abs(value) < 1e15 else { return nil }
        return Int(value)
    }

    public subscript(key: String) -> JSONValue? { object?[key] }

    public init(any value: Any?) {
        self = value.map(JSONValue.convert) ?? .null
    }

    public static func parse(_ data: Data) -> JSONValue? {
        guard let any = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else { return nil }
        return convert(any)
    }

    public func jsonData() -> Data? {
        try? JSONSerialization.data(withJSONObject: foundationValue, options: [.sortedKeys, .fragmentsAllowed])
    }

    public var foundationValue: Any {
        switch self {
        case .null: return NSNull()
        case .bool(let value): return value
        case .number(let value): return value
        case .string(let value): return value
        case .array(let value): return value.map(\.foundationValue)
        case .object(let value): return value.mapValues(\.foundationValue)
        }
    }

    static func convert(_ value: Any) -> JSONValue {
        if value is NSNull { return .null }
        if let number = value as? NSNumber {
            if isBoolean(number) { return .bool(number.boolValue) }
            return .number(number.doubleValue)
        }
        if let text = value as? String { return .string(text) }
        if let list = value as? [Any] { return .array(list.map(convert)) }
        if let table = value as? [String: Any] { return .object(table.mapValues(convert)) }
        return .null
    }

    /// JSON booleans arrive as NSNumber. On Apple that is a CFBoolean; on Linux it is a bool-typed number.
    static func isBoolean(_ number: NSNumber) -> Bool {
        #if os(Linux)
        let type = String(cString: number.objCType)
        return type == "c" || type == "B"
        #else
        return CFGetTypeID(number) == CFBooleanGetTypeID()
        #endif
    }
}

extension JSONValue: ExpressibleByNilLiteral {
    public init(nilLiteral: ()) { self = .null }
}
extension JSONValue: ExpressibleByBooleanLiteral {
    public init(booleanLiteral value: Bool) { self = .bool(value) }
}
extension JSONValue: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int) { self = .number(Double(value)) }
}
extension JSONValue: ExpressibleByFloatLiteral {
    public init(floatLiteral value: Double) { self = .number(value) }
}
extension JSONValue: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) { self = .string(value) }
}
extension JSONValue: ExpressibleByArrayLiteral {
    public init(arrayLiteral elements: JSONValue...) { self = .array(elements) }
}
extension JSONValue: ExpressibleByDictionaryLiteral {
    public init(dictionaryLiteral elements: (String, JSONValue)...) {
        self = .object(Dictionary(elements, uniquingKeysWith: { _, last in last }))
    }
}
