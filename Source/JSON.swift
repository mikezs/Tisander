//
//  JSON.swift
//  Tisander
//
//  Created by Mike Bignell on 22/06/2018.
//  Copyright © 2018 Mike Bignell. All rights reserved.
//

import Foundation

/**
 Errors when parsing JSON string
 */
public enum SerializationError: String, Error {
    /// Unterminated object. Opening curley brace without a close
    case unterminatedObject
    /// Unterminated Array. Opening square brackets without a close
    case unterminatedArray
    /// Unterminated string. Opening double quote without matching ending one
    case unterminatedString
    /// Invalid JSON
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

/// Element of JSON structure, can be an array element or a key/value
public protocol JSONElement: Value {}

/// Any value for JSON, can be Object, array, number, string, boolean or null
public protocol Value: JSONStringRepresentable {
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

/// A JSON object: key/value pairs in the order of the document
public typealias JSONObject = [JSON.ObjectElement]
/// A JSON array
public typealias JSONArray = [JSON.ArrayElement]

/// Protocol to provide a string representation of the JSON structure
public protocol JSONStringRepresentable {
    /**
     String representation of the JSON
     - returns: string with the json sub-value
     */
    func stringRepresentation() -> String
}

extension Value {
    /**
     Convert a JSON value (object, array, string, number, boolean or null) into a JSON string
     - returns: JSON representation of the value
     */
    public func toJSONString() -> String {
        return stringRepresentation()
    }
    /**
     Convert a JSON value into UTF-8 encoded JSON data
     - returns: JSON representation of the value
     */
    public func toJSONData() -> Data {
        return Data(stringRepresentation().utf8)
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
    
    /// Get all keys in the key/value set, returns nil if the array is not keys/values.
    public var keys: [String]? {
        return (self as? [JSON.ObjectElement])?.compactMap { $0.key }
    }
    
    /// Get all values in the current structure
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
     Set the value for a key. An existing key keeps its position, a new key is appended.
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
     Remove a key from the object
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

extension Bool: Value {
    /**
     Return the string representation of this boolean
     - returns: either 'true' or 'false'
     */
    public func stringRepresentation() -> String { return self ? "true" : "false" }
}
extension Int: Value {
    /**
     Return the string representation of this integer
     - returns: integer as string
     */
    public func stringRepresentation() -> String { return String(self) }
}
extension Double: Value {
    /**
     Return the string representation of this double precision floating point number
     - returns: double as string. Uses default system number formatter. JSON has no representation for infinity and NaN, so they are written as null
     */
    public func stringRepresentation() -> String { return isFinite ? String(self) : "null" }
}
extension String: Value {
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
extension JSON.ArrayElement: JSONElement {
    /**
     Return the string representation of this array element
     - returns: string representation of this array element
     */
    public func stringRepresentation() -> String { return "\(self.value.stringRepresentation())" }
}
extension JSON.ObjectElement: JSONElement {
    /**
     Return the string representation of this object
     - returns: string representation of this object with a "key":value
     */
    public func stringRepresentation() -> String { return "\(self.key.stringRepresentation()):\(self.value.stringRepresentation())" }
}
extension JSON.NULL: Value {
    /**
     Return the string representation of this null
     - returns: "null"
     */
    public func stringRepresentation() -> String { return "null" }
}

extension Array: Value, JSONStringRepresentable where Array.Element: JSONElement {
    /**
     Return the string representation of this JSON structure
     - returns: string representation of this JSON structure
     */
    public func stringRepresentation() -> String {
        if Array.Element.self == JSON.ObjectElement.self {
            return "{\( (self as? [JSON.ObjectElement])?.map { $0.stringRepresentation() }.joined(separator: ",") ?? "" )}"
        } else if Array.Element.self == JSON.ArrayElement.self {
            return "[\( (self as? [JSON.ArrayElement])?.map { $0.stringRepresentation() }.joined(separator: ",") ?? "" )]"
        }
        
        return ""
    }
}

/**
 Create a representation of the JSON document that is parsed. Does not use Apple's `JSONSerialization` class and therefore keeps the order of the keys in the set as it's enountered.
 */
open class JSON {
    /// Representation for null value
    public class NULL {
        public init() {}
    }
    
    /// Array element representation
    public struct ArrayElement {
        /// Array element value
        public var value: Value
        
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
        
        public init(key: String, value: Value) {
            self.key = key
            self.value = value
        }
    }
    
    public static func parse(data: Data) throws -> Value {
        let str = String(data: data, encoding: .utf8)
        if let str = str {
            return try JSON.parse(string: str)
        } else {
            throw SerializationError.invalidJSON
        }
    }
    
    /**
     Return a JSON structure value
     
     - parameter string: String representation of JSON
     - returns: An array of `ArrayElement`s or `ObjectElemet`s
     - throws: `SerializationError`
     */
    public static func parse(string: String) throws -> Value {
        
        let json = JSON()
        
        var index = string.startIndex
        
        // Run space parser to remove beginning spaces
        _ = json.spaceParser(string, index: &index)
        
        if let arrayElements = try json.arrayParser(string, index: &index) {
            return arrayElements
        } else if let objectElements = try json.objectParser(string, index: &index) {
            return objectElements
        }
        
        throw SerializationError.invalidJSON
    }
    
    /**
     Convert JSON compatible Foundation objects (e.g. dictionary and array literals) into a JSON structure.
     The key order of dictionaries is not defined, use `JSON.object(_:)` to create an object with a defined key order.
     
     - parameter object: object which can be serialized by `JSONSerialization`
     - returns: An array of `ArrayElement`s or `ObjectElemet`s
     - throws: errors of `JSONSerialization` or `SerializationError`
     */
    public static func parse(object: Any) throws -> Value {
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
     Function to parse object
     
     Starts by checking for a {
     Next checks for the key of the object
     finally the value of the key
     Uses - KeyParser,SpaceParser,valueParser and endofsetParser
     Finally checks for the end of the main Object with a }
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: An array of `ObjectElemet`s
     - throws: `SerializationError.unterminatedObject`
     */
    private func objectParser(_ jsonString: String, index: inout String.Index) throws -> [ObjectElement]? {
        guard index != jsonString.endIndex, jsonString[index] == "{" else { return nil }
        
        var parsedDict = [ObjectElement]()
        index = jsonString.index(after: index)
        
        while true {
            if let key = try keyParser(jsonString,index: &index) {
                _ = spaceParser(jsonString, index: &index)
                
                guard let _ = colonParser(jsonString, index: &index) else { return nil }
                
                if let value = try valueParser(jsonString, index: &index) {
                    parsedDict.append(ObjectElement(key: key, value: value))
                }
                
                _ = spaceParser(jsonString, index: &index)
                
                if let _ = endOfSetParser(jsonString, index: &index) {
                    return parsedDict
                }
            } else if index == jsonString.endIndex {
                throw SerializationError.unterminatedObject
            } else if jsonString[index] == "}" || isSpace(jsonString[index]) {
                _ = spaceParser(jsonString, index: &index)
                
                guard let _ = endOfSetParser(jsonString, index: &index) else {
                    throw SerializationError.unterminatedObject
                }
                
                return parsedDict
            } else {
                break
            }
        }
        
        return nil
    }
    
    /**
     Function to check key value in an object
     
     Uses SpaceParser and StringParser
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: Key string or nil
     - throws: `SerializationError`
     */
    private func keyParser(_ jsonString: String, index: inout String.Index) throws -> String? {
        _ = spaceParser(jsonString, index: &index)
        
        return try stringParser(jsonString, index: &index) ?? nil
    }
    
    /**
     Function to check for a colon
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: Colon or null
     */
    @discardableResult
    private func colonParser(_ jsonString: String, index: inout String.Index) -> String? {
        guard index != jsonString.endIndex, jsonString[index] == ":" else { return nil }
        
        index = jsonString.index(after: index)
        
        return ":"
    }
    
    /**
     Function to check value in an object
     
     SpaceParser to remove spaces
     pass it to the elemParser
     stores the returned element in a variable called value
     after which the string is then passed to the space and comma parser
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: a JSON value
     - throws: `SerializationError`
     */
    private func valueParser(_ jsonString:String, index: inout String.Index) throws -> (Value)? {
        _ = spaceParser(jsonString, index: &index)
        
        guard let value = try elemParser(jsonString, index: &index) else { return nil }
        
        _ = spaceParser(jsonString, index: &index)
        _ = commaParser(jsonString, index: &index)
        
        return value
    }
    
    /**
     Function to check end of object
     
     Checks for a }
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: a closing curley brace
     */
    @discardableResult
    private func endOfSetParser(_ jsonString:String, index: inout String.Index) -> Bool? {
        guard jsonString[index] == "}" else { return nil }
        
        index = jsonString.index(after: index)
        
        return true
    }
    
    /**
     Function to parser an array
     
     Starts by checking for a [
     After which it is passed to an elemParser store the returned value in another array called parsed array
     Uses elemParser,SpaceParser,commaParser,endOfArrayParser
     Finally checks for a ] to mark the end of the array
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: an array of elements
     - throws: `SerializationError`
     */
    private func arrayParser(_ jsonString: String, index: inout String.Index) throws -> [ArrayElement]? {
        guard jsonString[index] == "[" else { return nil }
        
        var parsedArray = [ArrayElement]()
        index = jsonString.index(after: index)
        
        while true {
            if let returnedElem = try elemParser(jsonString, index: &index) {
                parsedArray.append(ArrayElement(value: returnedElem))
                _ = spaceParser(jsonString, index: &index)
                
                if let _ = commaParser(jsonString, index: &index) {
                    
                } else if let _ = endOfArrayParser(jsonString, index: &index) {
                    return parsedArray
                } else {
                    return nil
                }
            } else if index == jsonString.endIndex {
                throw SerializationError.unterminatedArray
            } else if jsonString[index] == "]" || isSpace(jsonString[index]) {
                _ = spaceParser(jsonString, index: &index)
                
                guard let _ = endOfArrayParser(jsonString, index: &index) else {
                    throw SerializationError.unterminatedArray
                }
                
                return parsedArray
            } else {
                throw SerializationError.invalidArrayElement
            }
        }
    }
    
    /**
     Parsing elements in Array or value in a key/value pair
     
     Uses StringParser,numberParser,arrayParser,objectParser and nullParser
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: element
     - throws: `SerializationError`
     */
    private func elemParser(_ jsonString:String, index: inout String.Index) throws -> (Value)? {
        guard index != jsonString.endIndex else { throw SerializationError.unexpectedEndOfFile }
        _ = spaceParser(jsonString, index: &index)
        
        if let value = try stringParser(jsonString, index: &index) {
            return value
        } else if let value = try numberParser(jsonString, index: &index) {
            return value
        } else if let value = booleanParser(jsonString, index: &index) {
            return value
        } else if let value = try arrayParser(jsonString, index: &index) {
            return value
        } else if let value = try objectParser(jsonString, index: &index) {
            return value
        } else if let value = nullParser(jsonString, index: &index) {
            return value
        }
        
        return nil
    }
    
    /**
     Function to check end of array
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: boolean
     */
    private func endOfArrayParser(_ jsonString:String, index: inout String.Index) -> Bool? {
        guard index != jsonString.endIndex, jsonString[index] == "]" else { return nil }
        
        index = jsonString.index(after: index)
        
        return true
    }
    
    /**
     Function to check for a whitespace character
     
     - parameter character: Character to test for being a space
     - returns: boolean
     */
    private func isSpace(_ character: Character) -> Bool {
        // "\r\n" is a single Character (grapheme cluster) in Swift
        return [" ", "\t", "\n", "\r", "\r\n"].contains(character)
    }
    
    /**
     Space parser
     
     Uses `isSpace` function
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: spaces captured or nil if there was no spaces
     */
    @discardableResult
    private func spaceParser(_ jsonString: String, index: inout String.Index) -> String? {
        guard index != jsonString.endIndex, isSpace(jsonString[index]) else { return nil }
        
        let startingIndex = index
        
        while index != jsonString.endIndex {
            guard isSpace(jsonString[index]) else { break }
            
            index = jsonString.index(after: index)
        }
        
        return String(jsonString[startingIndex ..< index])
    }
    
    /**
     Function to check for a single digit
     
     - parameter character: Character to test if it is a digit
     - returns: boolean for if the character is a digit
     */
    private func isDigit(_ character: Character) -> Bool {
        return "0" ... "9" ~= character
    }
    
    /**
     Function to consume a number
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: spaces captured or nil if there was no spaces
     */
    private func consumeNumber(_ jsonString: String, index: inout String.Index) {
        while isDigit(jsonString[index]) {
            guard jsonString.index(after: index) != jsonString.endIndex else { break }
            
            index = jsonString.index(after: index)
        }
    }
    
    /**
     Number parser
     
     This method check all json valid numbers including exponents
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: Number value, usually either `Double` or `Int`
     - throws: `SerializationError`
     */
    private func numberParser(_ jsonString: String, index: inout String.Index) throws -> (Value)? {
        let startingIndex = index
        var isInteger = true
        
        // When number is negative i.e. starts with "-"
        if jsonString[startingIndex] == "-" {
            guard jsonString.index(after: index) != jsonString.endIndex else { return nil }
            
            index = jsonString.index(after: index)
        }
        
        guard isDigit(jsonString[index]) else { return nil }
        
        consumeNumber(jsonString,index: &index)
        
        // For decimal points
        if jsonString[index] == "." {
            guard jsonString.index(after: index) != jsonString.endIndex else { return nil }
            
            index = jsonString.index(after: index)
            isInteger = false
            
            guard isDigit(jsonString[index]) else {
                throw SerializationError.invalidNumberMissingFractionalElement
            }
            
            consumeNumber(jsonString,index: &index)
        }
        
        // For exponents
        if String(jsonString[index]).lowercased() == "e" {
            guard jsonString.index(after: index) != jsonString.endIndex else { return nil }
            
            index = jsonString.index(after: index)
            isInteger = false
            
            if jsonString[index] == "-" || jsonString[index] == "+" {
                index = jsonString.index(after: index)
            }
            
            guard isDigit(jsonString[index]) else {
                throw SerializationError.invalidNumberMissingExponent
            }
            
            consumeNumber(jsonString,index: &index)
        }
        
        let literal = jsonString[startingIndex ..< index]
        
        // integer literals are parsed directly, a Double can not represent all Int values exactly
        if isInteger, let int = Int(literal) {
            return int
        }
        
        guard let double = Double(literal) else { return nil }
        
        // integral values like 1e2 or 5.0 are returned as Int if they fit into Int, all other values (e.g. 1e30) as Double
        // (integer literals which do not fit into Int are kept as Double: their rounded value may fit into Int)
        if !isInteger, double.truncatingRemainder(dividingBy: 1.0) == 0.0, let int = Int(exactly: double) {
            return int
        }
        
        return double
    }
    
    /**
     String parser
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: String value that was parsed
     - throws: `SerializationError`
     */
    private func stringParser(_ jsonString: String, index: inout String.Index) throws -> String? {
        guard index != jsonString.endIndex, jsonString[index] == "\"" else { return nil }
        
        index = jsonString.index(after: index)
        let startingIndex = index
        var parsedString = ""
        
        // escape sequences are decoded while scanning, so that every sequence is only decoded once
        while index != jsonString.endIndex {
            let character = jsonString[index]
            index = jsonString.index(after: index)
            
            if character == "\"" {
                return parsedString
            }
            guard character == "\\" else {
                parsedString.append(character)
                continue
            }
            guard index != jsonString.endIndex else { break }
            
            let escapedCharacter = jsonString[index]
            index = jsonString.index(after: index)
            
            switch escapedCharacter {
            case "\"": parsedString.append("\"")
            case "\\": parsedString.append("\\")
            case "/": parsedString.append("/")
            case "b": parsedString.append("\u{08}")
            case "f": parsedString.append("\u{0C}")
            case "n": parsedString.append("\n")
            case "r": parsedString.append("\r")
            case "t": parsedString.append("\t")
            case "u": parsedString.unicodeScalars.append(try unicodeEscapeParser(jsonString, index: &index))
            default:
                // unknown escape sequence: keep it as it is
                parsedString.append("\\")
                parsedString.append(escapedCharacter)
            }
        }
        
        index = startingIndex
        throw SerializationError.unterminatedString
    }
    
    /**
     Parses the 4 hex digits of a \u escape sequence
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: value of the hex digits
     - throws: `SerializationError`
     */
    private func hexParser(_ jsonString: String, index: inout String.Index) throws -> UInt32 {
        var value: UInt32 = 0
        for _ in 0 ..< 4 {
            guard index != jsonString.endIndex else { throw SerializationError.unterminatedString }
            guard jsonString[index].isASCII, let digit = jsonString[index].hexDigitValue else { throw SerializationError.invalidJSON }
            value = value << 4 | UInt32(digit)
            index = jsonString.index(after: index)
        }
        return value
    }
    
    /**
     Parses a \u escape sequence (the index is located after the "u")
     
     Characters outside the Basic Multilingual Plane are encoded as UTF-16 surrogate pair (two \u escape sequences).
     Invalid surrogates are replaced by the Unicode replacement character.
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: the decoded unicode scalar
     - throws: `SerializationError`
     */
    private func unicodeEscapeParser(_ jsonString: String, index: inout String.Index) throws -> Unicode.Scalar {
        let replacementCharacter: Unicode.Scalar = "\u{FFFD}"
        let code = try hexParser(jsonString, index: &index)
        
        if code >= 0xDC00 && code < 0xE000 {
            // low surrogate without high surrogate
            return replacementCharacter
        }
        guard code >= 0xD800 && code < 0xDC00 else {
            return Unicode.Scalar(code) ?? replacementCharacter
        }
        
        // high surrogate, must be followed by a low surrogate
        guard jsonString[index...].hasPrefix("\\u") else { return replacementCharacter }
        var lowIndex = jsonString.index(index, offsetBy: 2)
        let low = try hexParser(jsonString, index: &lowIndex)
        guard low >= 0xDC00 && low < 0xE000 else { return replacementCharacter }
        
        index = lowIndex
        return Unicode.Scalar(0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)) ?? replacementCharacter
    }
    
    /**
     Comma parser
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: Comma or nil if none was found
     */
    @discardableResult
    private func commaParser(_ jsonString: String, index: inout String.Index) -> String? {
        guard index != jsonString.endIndex, jsonString[index] == "," else { return nil }
        
        index = jsonString.index(after: index)
        return ","
    }
    
    /**
     Boolean parser
     
     advances the index by 4 and checks for true or by 5 and checks for false
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: Result of boolean parser or nil if wasn't found
     */
    private func booleanParser(_ jsonString: String, index: inout String.Index) -> Bool? {
        let startingIndex = index
        
        if let advancedIndex = jsonString.index(index, offsetBy: 4, limitedBy: jsonString.endIndex) {
            index = advancedIndex
        } else {
            return nil
        }
        
        if jsonString[startingIndex ..< index] == "true" {
            return true
        }
        
        if index != jsonString.endIndex {
            index = jsonString.index(after: index)
            
            if jsonString[startingIndex ..< index]  == "false" {
                return false
            }
        }
        
        index = startingIndex
        
        return nil
    }
    
    /**
     Null parser
     
     Advances the index by 4 and checks for null
     
     - parameter jsonString: String representation of JSON
     - parameter index: Current index in json document
     - returns: Result of boolean parser or nil if wasn't found
     */
    private func nullParser(_ jsonString: String, index: inout String.Index) -> NULL? {
        let startingIndex = index
        
        if let advancedIndex = jsonString.index(index, offsetBy: 4, limitedBy: jsonString.endIndex) {
            index = advancedIndex
        } else {
            return nil
        }
        
        if jsonString[startingIndex ..< index].lowercased() == "null" {
            return NULL()
        }
        
        index = startingIndex
        
        return nil
    }
}
