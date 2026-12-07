//
//  JSON.swift
//  Tisander
//
//  Created by Mike Bignell on 22/06/2018.
//  Copyright © 2018 Mike Bignell. All rights reserved.
//

import Foundation

/**
 Errors reported while parsing JSON.
 */
public enum SerializationError: String, Error {
    /// Unterminated object. Opening curley brace without a close
    case unterminatedObject
    /// Unterminated Array. Opening square brackets without a close
    case unterminatedArray
    /// Unterminated string. Opening double quote without matching ending one
    case unterminatedString
    /// Invalid JSON, unsupported input, or a numeric literal outside the finite `Double` range.
    case invalidJSON
    /// Invalid array element. One of the elements in the array was not valid
    case invalidArrayElement
    /// Number missing it's exponent part
    case invalidNumberMissingExponent
    /// Number was missing it's fractional element
    case invalidNumberMissingFractionalElement
    /// Reached the end of the file unexpectedly
    case unexpectedEndOfFile
}

/**
 Element of JSON structure, can be an array element or a key/value.
 Internal so that only `JSONObject` and `JSONArray` are arrays which are values: clients can't add element types without a JSON representation.
 */
internal protocol JSONElement: Value {}

/// Serialization of the JSON structures (`JSONObject` and `JSONArray`)
internal protocol JSONStructureRepresentable {
    func structureRepresentation() -> String
}

/// Any value for JSON, can be Object, array, number, string, boolean or null
public protocol Value {
    /**
     Subscript for getting values from keys
     - parameter key: key for value
     - returns: value for key. Also returns nil if it is not a key/value structure
     */
    subscript(key: String) -> Value? { get }
    /**
     Subscript for retrieving items from an array at index
     - parameter index: index for value
     - returns: value at index
     */
    subscript(index: Int) -> Value? { get }
}

/// An ordered collection of JSON object members.
public typealias JSONObject = [JSON.ObjectElement]
/// A JSON array
public typealias JSONArray = [JSON.ArrayElement]

/**
 Adopt this protocol on a custom `Value` to supply its JSON representation.
 Tisander writes custom values without this conformance as `null`.
 */
public protocol JSONStringRepresentable {
    /**
     - returns: A complete JSON value as a string.
     */
    func stringRepresentation() -> String
}

extension Value {
    /// JSON representation of the value, or null if the value does not conform to `JSONStringRepresentable`
    var jsonStringRepresentation: String {
        if let structure = self as? JSONStructureRepresentable {
            return structure.structureRepresentation()
        }
        return (self as? JSONStringRepresentable)?.stringRepresentation() ?? "null"
    }
    /**
     Convert a JSON value (object, array, string, number, boolean or null) into a JSON string.
     Custom values which don't conform to `JSONStringRepresentable` are written as `null`.
     - returns: JSON representation of the value
     */
    public func toJSONString() -> String {
        return jsonStringRepresentation
    }
    /**
     Convert a JSON value into UTF-8 encoded JSON data.
     Custom values which don't conform to `JSONStringRepresentable` are written as `null`.
     - returns: JSON representation of the value
     */
    public func toJSONData() -> Data {
        return Data(jsonStringRepresentation.utf8)
    }
}

public extension Value {
    /**
     Subscript for getting values from keys
     - parameter key: key for value
     - returns: value for key. Also returns nil if it is not a key/value structure
     */
    public subscript(key: String) -> Value? {
        get {
            return (self as? [JSON.ObjectElement])?.reduce(nil, { (result, element) -> Value? in
                guard result == nil else { return result }
                
                return element.key == key ? element.value : nil
            })
        }
    }
    /**
     Subscript for getting values from indexes
     - parameter index: index to retrieve
     - returns: value if index is valid and the subject is an array of `JSON.ArrayElement`s
     */
    public subscript(index: Int) -> Value? {
        get {
            guard let elementArray = self as? [JSON.ArrayElement],
                index >= 0,
                index <  elementArray.count
                else { return nil }
            
            return ((elementArray as [Any])[index] as? JSON.ArrayElement)?.value
        }
    }
    
    /// The object's keys in order. Use `asObject` to distinguish an empty object from an empty array.
    public var keys: [String]? {
        return (self as? [JSON.ObjectElement])?.compactMap { $0.key }
    }
    
    /// The values in an object or array, in order.
    public var values: [Value]? {
        return (self as? [JSON.ArrayElement])?.map { $0.value } ?? (self as? [JSON.ObjectElement])?.map { $0.value }
    }
    
    /// The value if it is an object. Unlike `as? JSONObject`, an empty array is not considered to be an object.
    public var asObject: JSONObject? {
        return type(of: self) == JSONObject.self ? (self as! JSONObject) : nil
    }
    
    /// The value if it is an array. Unlike `as? JSONArray`, an empty object is not considered to be an array.
    public var asArray: JSONArray? {
        return type(of: self) == JSONArray.self ? (self as! JSONArray) : nil
    }
    
    /// true if the value is null
    public var isNull: Bool {
        return self is JSON.NULL
    }
}

public extension Array where Element == JSON.ObjectElement {
    /**
     Check if the object contains a key
     - parameter key: key to look for
     - returns: true if the key exists
     */
    func has(_ key: String) -> Bool {
        return contains(where: { $0.key == key })
    }
    /**
     Replace the value of the first matching key in place or append a new key at the end.
     - parameter key: key to set
     - parameter value: new value
     */
    mutating func set(_ key: String, _ value: Value) {
        if let index = firstIndex(where: { $0.key == key }) {
            self[index] = JSON.ObjectElement(key: key, value: value)
        } else {
            append(JSON.ObjectElement(key: key, value: value))
        }
    }
    /**
     Remove all members with the given key.
     - parameter key: key to remove
     */
    mutating func removeValue(forKey key: String) {
        removeAll(where: { $0.key == key })
    }
}

public extension Array where Element == JSON.ArrayElement {
    /**
     Append a value to the array
     - parameter value: value to append
     */
    mutating func append(value: Value) {
        append(JSON.ArrayElement(value: value))
    }
}

extension Bool: Value, JSONStringRepresentable {
    /**
     Return the string representation of this boolean
     - returns: either 'true' or 'false'
     */
    public func stringRepresentation() -> String { return self ? "true" : "false" }
}
extension Int: Value, JSONStringRepresentable {
    /**
     Return the string representation of this integer
     - returns: integer as string
     */
    public func stringRepresentation() -> String { return String(self) }
}
extension Double: Value, JSONStringRepresentable {
    /**
     Return the string representation of this double precision floating point number
     - returns: The number as JSON, or `null` for infinity or NaN.
     */
    public func stringRepresentation() -> String { return isFinite ? String(self) : "null" }
}
extension String: Value, JSONStringRepresentable {
    /**
     Return the string as JSON string literal
     - returns: string in quotes, with quotes, backslashes and control characters escaped
     */
    public func stringRepresentation() -> String {
        var escaped = "\""
        for scalar in unicodeScalars {
            switch scalar {
            case "\"": escaped.append("\\\"")
            case "\\": escaped.append("\\\\")
            case "\n": escaped.append("\\n")
            case "\r": escaped.append("\\r")
            case "\t": escaped.append("\\t")
            case "\u{08}": escaped.append("\\b")
            case "\u{0C}": escaped.append("\\f")
            default:
                if scalar.value < 0x20 {
                    escaped.append(String(format: "\\u%04x", scalar.value))
                } else {
                    escaped.unicodeScalars.append(scalar)
                }
            }
        }
        escaped.append("\"")
        return escaped
    }
}
extension JSON.ArrayElement: JSONElement, JSONStringRepresentable {
    /**
     Return the string representation of this array element
     - returns: string representation of this array element
     */
    public func stringRepresentation() -> String { return self.value.jsonStringRepresentation }
}
extension JSON.ObjectElement: JSONElement, JSONStringRepresentable {
    /// The "key":value member, only valid inside an object's braces
    var memberRepresentation: String {
        return "\(self.key.stringRepresentation()):\(self.value.jsonStringRepresentation)"
    }
    /**
     Return the string representation of this key/value pair as a standalone value.
     A bare "key":value member is not valid JSON in a value position, so the pair is written as an object with one member.
     - returns: object with this key/value pair, e.g. {"key":value}
     */
    public func stringRepresentation() -> String { return "{\(memberRepresentation)}" }
}
extension JSON.NULL: Value, JSONStringRepresentable {
    /**
     Return the string representation of this null
     - returns: "null"
     */
    public func stringRepresentation() -> String { return "null" }
}

extension Array: Value, JSONStructureRepresentable where Array.Element: JSONElement {
    /**
     Return the string representation of this JSON structure
     - returns: string representation of this JSON structure
     */
    func structureRepresentation() -> String {
        if Array.Element.self == JSON.ObjectElement.self {
            return "{\( (self as? [JSON.ObjectElement])?.map { $0.memberRepresentation }.joined(separator: ",") ?? "" )}"
        } else if Array.Element.self == JSON.ArrayElement.self {
            return "[\( (self as? [JSON.ArrayElement])?.map { $0.stringRepresentation() }.joined(separator: ",") ?? "" )]"
        }

        // unreachable: JSONElement is internal and only adopted by ObjectElement and ArrayElement
        return "null"
    }
}

/**
 Parse and construct ordered JSON values.

 Parsing a string or UTF-8 data preserves object key order at every level. Use `object(_:)` to construct an object with a specified key order.
 */
open class JSON {
    /// Representation for null value
    public class NULL {
        /// Create a JSON `null` value.
        public init() {}
    }
    
    /// Array element representation
    public struct ArrayElement {
        /// Array element value
        public var value: Value
        
        /// Create an array element containing the given value.
        public init(value: Value) {
            self.value = value
        }
    }
    
    /// Object element representation
    public struct ObjectElement {
        /// Object element key
        public var key: String
        /// Object element value
        public var value: Value
        
        /// Create an object member with the given key and value.
        public init(key: String, value: Value) {
            self.key = key
            self.value = value
        }
    }
    
    /**
     Parse a UTF-8 JSON document with an object or array at the top level.

     - parameter data: The UTF-8 encoded JSON. A leading UTF-8 byte order mark is accepted.
     - returns: A `JSONObject` or `JSONArray` as a `Value`.
     - throws: `SerializationError`, including `invalidJSON` for invalid UTF-8 or numeric overflow.
     */
    public static func parse(data: Data) throws -> Value {
        // documents which are not valid UTF-8 are rejected
        guard String(data: data, encoding: .utf8) != nil else {
            throw SerializationError.invalidJSON
        }
        var parser = Parser(bytes: [UInt8](data))
        return try parser.parseDocument()
    }
    
    /**
     Parse a JSON string with an object or array at the top level.
     
     - parameter string: The JSON document.
     - returns: A `JSONObject` or `JSONArray` as a `Value`.
     - throws: `SerializationError`, including `invalidJSON` for numeric overflow.
     */
    public static func parse(string: String) throws -> Value {
        var parser = Parser(bytes: Array(string.utf8))
        return try parser.parseDocument()
    }
    
    /**
     Convert a JSON-compatible Foundation array or dictionary using `JSONSerialization`.
     Use `JSON.object(_:)` to specify the order of object keys when constructing an object.
     
     - parameter object: array or dictionary which can be serialized by `JSONSerialization`
     - returns: A `JSONObject` or `JSONArray` as a `Value`.
     - throws: `SerializationError.invalidJSON` if `JSONSerialization` can't serialize the object
       (e.g. a top-level scalar, a non-string key, NaN or an unsupported type), errors of `JSONSerialization` or `SerializationError`
     */
    public static func parse(object: Any) throws -> Value {
        // JSONSerialization raises an Objective-C exception for unsupported input, which can't be caught in Swift
        guard JSONSerialization.isValidJSONObject(object) else { throw SerializationError.invalidJSON }
        return try parse(data: JSONSerialization.data(withJSONObject: object, options: []))
    }
    
    /**
     Create an object with the given key/value pairs in this order
     
     - parameter pairs: keys and values, e.g. `["id": 1, "title": "a"]`
     - returns: the object
     */
    public static func object(_ pairs: KeyValuePairs<String, Value>) -> JSONObject {
        return pairs.map { ObjectElement(key: $0.key, value: $0.value) }
    }
    
    /**
     Recursive descent parser working on the UTF-8 bytes of the document
     
     Working on bytes instead of Characters is faster and avoids that Swift's grapheme clustering
     merges syntax characters with the following character (e.g. a quote followed by a combining mark).
     */
    private struct Parser {
        let bytes: [UInt8]
        var pos = 0
        
        init(bytes: [UInt8]) {
            self.bytes = bytes
        }
        
        /**
         Parse the document; the root must be an object or array
         
         - returns: An array of `ArrayElement`s or `ObjectElemet`s
         - throws: `SerializationError`
         */
        mutating func parseDocument() throws -> Value {
            // skip UTF-8 byte order mark
            if bytes.count >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF { pos = 3 }
            skipSpace()
            if let array = try parseArray() {
                return array
            } else if let object = try parseObject() {
                return object
            }
            throw SerializationError.invalidJSON
        }
        
        private func isSpace(_ b: UInt8) -> Bool {
            return b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D
        }
        private mutating func skipSpace() {
            while pos < bytes.count && isSpace(bytes[pos]) { pos += 1 }
        }
        private func peek() -> UInt8? {
            return pos < bytes.count ? bytes[pos] : nil
        }
        private func isDigit(_ b: UInt8?) -> Bool {
            guard let b = b else { return false }
            return b >= UInt8(ascii: "0") && b <= UInt8(ascii: "9")
        }
        
        /// consumes the literal if it is at the current position
        private mutating func consume(literal: String, caseInsensitive: Bool = false) -> Bool {
            let literalBytes = Array(literal.utf8)
            guard pos + literalBytes.count <= bytes.count else { return false }
            for (i, b) in literalBytes.enumerated() {
                let actual = caseInsensitive ? bytes[pos + i] | 0x20 : bytes[pos + i]
                if actual != b { return false }
            }
            pos += literalBytes.count
            return true
        }
        
        /**
         Parse an element of an array or the value of a key/value pair
         
         - returns: element, nil if there is no valid element at the current position
         - throws: `SerializationError`
         */
        private mutating func parseElement() throws -> Value? {
            guard pos < bytes.count else { throw SerializationError.unexpectedEndOfFile }
            skipSpace()
            guard let b = peek() else { return nil }
            switch b {
            case UInt8(ascii: "\""):
                return try parseString()
            case UInt8(ascii: "-"), UInt8(ascii: "0") ... UInt8(ascii: "9"):
                return try parseNumber()
            case UInt8(ascii: "t"):
                return consume(literal: "true") ? true : nil
            case UInt8(ascii: "f"):
                return consume(literal: "false") ? false : nil
            case UInt8(ascii: "["):
                return try parseArray()
            case UInt8(ascii: "{"):
                return try parseObject()
            case UInt8(ascii: "n"), UInt8(ascii: "N"):
                // null is accepted case-insensitive
                return consume(literal: "null", caseInsensitive: true) ? NULL() : nil
            default:
                return nil
            }
        }
        
        /**
         Parse an object; commas between the key/value pairs are optional and a trailing comma is allowed
         
         - returns: An array of `ObjectElemet`s, nil if there is no object at the current position or it is not terminated correctly
         - throws: `SerializationError`
         */
        private mutating func parseObject() throws -> JSONObject? {
            guard peek() == UInt8(ascii: "{") else { return nil }
            pos += 1
            var object = JSONObject()
            while true {
                skipSpace()
                if peek() == UInt8(ascii: "\"") {
                    let key = try parseString()
                    skipSpace()
                    guard peek() == UInt8(ascii: ":") else { return nil }
                    pos += 1
                    skipSpace()
                    if let value = try parseElement() {
                        object.append(ObjectElement(key: key, value: value))
                        skipSpace()
                        if peek() == UInt8(ascii: ",") { pos += 1 }
                    }
                    skipSpace()
                    if peek() == UInt8(ascii: "}") {
                        pos += 1
                        return object
                    }
                } else if peek() == nil {
                    throw SerializationError.unterminatedObject
                } else if peek() == UInt8(ascii: "}") {
                    pos += 1
                    return object
                } else {
                    return nil
                }
            }
        }
        
        /**
         Parse an array; a trailing comma is allowed
         
         - returns: an array of elements, nil if there is no array at the current position or it is not terminated correctly
         - throws: `SerializationError`
         */
        private mutating func parseArray() throws -> JSONArray? {
            guard peek() == UInt8(ascii: "[") else { return nil }
            pos += 1
            var array = JSONArray()
            while true {
                if let element = try parseElement() {
                    array.append(ArrayElement(value: element))
                    skipSpace()
                    if peek() == UInt8(ascii: ",") {
                        pos += 1
                    } else if peek() == UInt8(ascii: "]") {
                        pos += 1
                        return array
                    } else {
                        return nil
                    }
                } else if peek() == nil {
                    throw SerializationError.unterminatedArray
                } else if peek() == UInt8(ascii: "]") {
                    pos += 1
                    return array
                } else {
                    throw SerializationError.invalidArrayElement
                }
            }
        }
        
        /**
         Parse the 4 hex digits of a \u escape sequence
         
         - returns: value of the hex digits
         - throws: `SerializationError`
         */
        private mutating func parseHex(at position: Int) throws -> UInt32 {
            guard position + 4 <= bytes.count else { throw SerializationError.unterminatedString }
            var value: UInt32 = 0
            for b in bytes[position ..< position + 4] {
                value <<= 4
                switch b {
                case UInt8(ascii: "0") ... UInt8(ascii: "9"): value |= UInt32(b - UInt8(ascii: "0"))
                case UInt8(ascii: "a") ... UInt8(ascii: "f"): value |= UInt32(b - UInt8(ascii: "a") + 10)
                case UInt8(ascii: "A") ... UInt8(ascii: "F"): value |= UInt32(b - UInt8(ascii: "A") + 10)
                default: throw SerializationError.invalidJSON
                }
            }
            return value
        }
        
        /**
         Parse a \u escape sequence (the position is located after the "u")
         
         Characters outside the Basic Multilingual Plane are encoded as UTF-16 surrogate pair (two \u escape sequences).
         Invalid surrogates are replaced by the Unicode replacement character.
         
         - returns: the decoded unicode scalar
         - throws: `SerializationError`
         */
        private mutating func parseUnicodeEscape() throws -> Unicode.Scalar {
            let replacementCharacter: Unicode.Scalar = "\u{FFFD}"
            let code = try parseHex(at: pos)
            pos += 4
            
            if code >= 0xDC00 && code < 0xE000 {
                // low surrogate without high surrogate
                return replacementCharacter
            }
            guard code >= 0xD800 && code < 0xDC00 else {
                return Unicode.Scalar(code) ?? replacementCharacter
            }
            
            // high surrogate, must be followed by a low surrogate
            guard pos + 2 <= bytes.count && bytes[pos] == UInt8(ascii: "\\") && bytes[pos + 1] == UInt8(ascii: "u") else {
                return replacementCharacter
            }
            let low = try parseHex(at: pos + 2)
            guard low >= 0xDC00 && low < 0xE000 else { return replacementCharacter }
            
            pos += 6
            return Unicode.Scalar(0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)) ?? replacementCharacter
        }
        
        /**
         Parse a string; escape sequences are decoded while scanning
         
         - returns: String value that was parsed
         - throws: `SerializationError`
         */
        private mutating func parseString() throws -> String {
            pos += 1 // "
            var buffer = [UInt8]()
            while true {
                guard pos < bytes.count else { throw SerializationError.unterminatedString }
                let b = bytes[pos]
                pos += 1
                if b == UInt8(ascii: "\"") {
                    break
                }
                guard b == UInt8(ascii: "\\") else {
                    buffer.append(b)
                    continue
                }
                guard pos < bytes.count else { throw SerializationError.unterminatedString }
                let escaped = bytes[pos]
                pos += 1
                switch escaped {
                case UInt8(ascii: "\""): buffer.append(0x22)
                case UInt8(ascii: "\\"): buffer.append(0x5C)
                case UInt8(ascii: "/"): buffer.append(0x2F)
                case UInt8(ascii: "b"): buffer.append(0x08)
                case UInt8(ascii: "f"): buffer.append(0x0C)
                case UInt8(ascii: "n"): buffer.append(0x0A)
                case UInt8(ascii: "r"): buffer.append(0x0D)
                case UInt8(ascii: "t"): buffer.append(0x09)
                case UInt8(ascii: "u"):
                    buffer.append(contentsOf: Array(String(Character(try parseUnicodeEscape())).utf8))
                default:
                    // unknown escape sequence: keep it as it is
                    buffer.append(UInt8(ascii: "\\"))
                    buffer.append(escaped)
                }
            }
            return String(decoding: buffer, as: UTF8.self)
        }
        
        private mutating func consumeDigits() -> Bool {
            let start = pos
            while isDigit(peek()) { pos += 1 }
            return pos > start
        }
        
        /**
         Parse a number
         
         Integer literals are parsed exactly as Int. Integral values in decimal or exponent notation (5.0, 1e2)
         are returned as Int if they fit into Int, all other numbers as Double.
         
         - returns: Number value, either `Int` or `Double`; nil if the document ends within the number
         - throws: `SerializationError.invalidJSON` if the number is beyond the finite `Double` range
         */
        private mutating func parseNumber() throws -> Value? {
            let start = pos
            var isInteger = true
            if peek() == UInt8(ascii: "-") { pos += 1 }
            guard consumeDigits() else { pos = start; return nil }
            if peek() == UInt8(ascii: ".") {
                pos += 1
                isInteger = false
                guard peek() != nil else { pos = start; return nil }
                guard consumeDigits() else { throw SerializationError.invalidNumberMissingFractionalElement }
            }
            if peek() == UInt8(ascii: "e") || peek() == UInt8(ascii: "E") {
                pos += 1
                isInteger = false
                if peek() == UInt8(ascii: "-") || peek() == UInt8(ascii: "+") { pos += 1 }
                guard peek() != nil else { pos = start; return nil }
                guard consumeDigits() else { throw SerializationError.invalidNumberMissingExponent }
            }
            // a number can not be the last part of a valid document
            guard peek() != nil else { pos = start; return nil }
            
            let literal = String(decoding: bytes[start ..< pos], as: UTF8.self)
            if isInteger, let int = Int(literal) {
                return int
            }
            guard let double = Double(literal) else { pos = start; return nil }
            // Double(_:) returns +-infinity for literals beyond the Double range, which JSON can't represent
            guard double.isFinite else { throw SerializationError.invalidJSON }
            // integer literals which do not fit into Int are kept as Double: their rounded value may fit into Int
            if !isInteger, double.truncatingRemainder(dividingBy: 1.0) == 0.0, let int = Int(exactly: double) {
                return int
            }
            return double
        }
    }
}
