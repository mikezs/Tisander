//
//  StringTests.swift
//  TisanderTests
//
//  Created by Mike Bignell on 26/06/2018.
//  Copyright © 2018 Mike Bignell. All rights reserved.
//

import XCTest
@testable import Tisander

class StringTests: TisanderTest {
    func testSimpleString() {
        let input = """
["a"]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "a")
    }
    
    func testEmptyString() {
        let input = """
[""]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "")
    }
    
    func testEscapedStringString() {
        let input = """
["\\a"]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "\\a")
    }
    
    func testEscapedCharsString() {
        let input = """
["\\n", "\\t", "\\r", "\\\"", "\\u00fc", "\\\\"]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "\n")
        XCTAssertEqual(json[1] as? String, "\t")
        XCTAssertEqual(json[2] as? String, "\r")
        XCTAssertEqual(json[3] as? String, "\"")
        XCTAssertEqual(json[4] as? String, "ü")
        XCTAssertEqual(json[5] as? String, "\\")
    }
    
    func testEscapedBackslashFollowedByLetter() {
        // ["a\\nb"] is the string a\nb (backslash followed by n), not a line break
        let input = """
["a\\\\nb", "C:\\\\temp", "\\\\\\""]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "a\\nb")
        XCTAssertEqual(json[1] as? String, "C:\\temp")
        XCTAssertEqual(json[2] as? String, "\\\"")
    }
    
    func testEscapedControlCharsString() {
        let input = """
["\\b", "\\f", "\\/"]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "\u{08}")
        XCTAssertEqual(json[1] as? String, "\u{0C}")
        XCTAssertEqual(json[2] as? String, "/")
    }
    
    func testEscapedUnicodeString() {
        let input = """
["\\u20ac", "\\u00E4\\u00f6", "\\u0000", "12 \\u20AC!"]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "€")
        XCTAssertEqual(json[1] as? String, "äö")
        XCTAssertEqual(json[2] as? String, "\u{0}")
        XCTAssertEqual(json[3] as? String, "12 €!")
    }
    
    func testEscapedSurrogatePairString() {
        let input = """
["\\ud83d\\ude00", "\\ud83d", "\\ude00", "\\ud83dx"]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "😀")
        // invalid surrogates are replaced by the replacement character
        XCTAssertEqual(json[1] as? String, "\u{FFFD}")
        XCTAssertEqual(json[2] as? String, "\u{FFFD}")
        XCTAssertEqual(json[3] as? String, "\u{FFFD}x")
    }
    
    func testInvalidUnicodeEscapeError() {
        let input = """
["\\u12g4"]
"""
        XCTAssertThrowsError(try JSON.parse(string: input)) { error in
            XCTAssertEqual(error as! SerializationError, SerializationError.invalidJSON)
        }
    }
    
    func testCombiningCharacterAfterQuote() {
        // a quote followed by a combining mark is a single Character in Swift
        let input = "[\"\u{0301}a\", \"e\u{0301}\"]"
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "\u{0301}a")
        XCTAssertEqual(json[1] as? String, "e\u{0301}")
    }
    
    func testByteOrderMark() {
        let input = "\u{FEFF}[\"a\"]"
        var json: Value
        do { json = try JSON.parse(data: input.data(using: .utf8)!) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? String, "a")
    }
    
    func testUnterminatedStringError() {
        // invalid JSON ["a\b\"] should throw SerializationError.unterminatedString
        let input = """
["a\\b\\"]
"""
        XCTAssertThrowsError(try JSON.parse(string: input)) { error in
            XCTAssertEqual(error as! SerializationError, SerializationError.unterminatedString)
        }
    }
    
    func testUnterminatedStringError2() {
        // invalid JSON ["a\\\"] should throw SerializationError.unterminatedString
        let input = """
["a\\\\\\"]
"""
        XCTAssertThrowsError(try JSON.parse(string: input)) { error in
            XCTAssertEqual(error as! SerializationError, SerializationError.unterminatedString)
        }
    }
    
    func testUnterminatedString() {
        let input = """
["]
"""
        do {
            _ = try JSON.parse(string: input)
            XCTFail()
        } catch let e {
            XCTAssert(e as? SerializationError == SerializationError.unterminatedString)
        }
    }
}
