//
//  NumberTests.swift
//  TisanderTests
//
//  Created by Mike Bignell on 26/06/2018.
//  Copyright © 2018 Mike Bignell. All rights reserved.
//

import XCTest
@testable import Tisander

class NumberTests: TisanderTest {
    func testPositiveInt() {
        let input = """
[1]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Int, 1)
    }
    
    func testNegativeInt() {
        let input = """
[-1]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Int, -1)
    }
    
    func testPositiveDouble() {
        let input = """
[1.1]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Double, 1.1)
    }
    
    func testNegativeDouble() {
        let input = """
[-1.1]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Double, -1.1)
    }
    
    func testPositiveExponent() {
        let input = """
[1e2]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Int, 100)
    }
    
    func testExplicitPositiveExponent() {
        let input = """
[1e+2]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Int, 100)
    }
    
    func testNegativeExponent() {
        let input = """
[1e-2]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Double, 0.01)
    }
    
    func testExponentWithoutValue() {
        let input = """
[1e]
"""
        do {
            let json = try JSON.parse(string: input)
            XCTFail("json is \(json)")
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidNumberMissingExponent)
        }
    }
    
    func testNegativeExponentWithoutValue() {
        let input = """
[1e-]
"""
        do {
            let json = try JSON.parse(string: input)
            XCTFail("json is \(json)")
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidNumberMissingExponent)
        }
    }
    
    func testNumberWithoutFractional() {
        let input = """
[1.]
"""
        do {
            let json = try JSON.parse(string: input)
            XCTFail("json is \(json)")
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidNumberMissingFractionalElement)
        }
    }
    
    func testNumberOnlyFractional() {
        let input = """
[.1]
"""
        do {
            let json = try JSON.parse(string: input)
            XCTFail("json is \(json)")
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidArrayElement)
        }
    }
    
    func testMissingExponentEndOfFile() {
        let input = """
[1e
"""
        do {
            let json = try JSON.parse(string: input)
            XCTFail("json is \(json)")
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidArrayElement)
        }
    }
    
    func testMissingFractionalEndOfFile() {
        let input = """
[1.
"""
        do {
            let json = try JSON.parse(string: input)
            XCTFail("json is \(json)")
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidArrayElement)
        }
    }
    
    func testOnlyDash() {
        let input = """
[-
"""
        do {
            let json = try JSON.parse(string: input)
            XCTFail("json is \(json)")
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidArrayElement)
        }
    }
    
    func testLargeInt() {
        // 9007199254740993 can not be represented exactly as Double
        let input = """
[9007199254740993, 9223372036854775807, -9223372036854775808]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Int, 9007199254740993)
        XCTAssertEqual(json[1] as? Int, Int.max)
        XCTAssertEqual(json[2] as? Int, Int.min)
    }
    
    func testNumbersOutOfIntRange() {
        // these numbers caused a crash when converting them to Int
        let input = """
[9223372036854775808, -9223372036854775809, 1e19, -1e19, 1e300]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json[0] as? Double, 9223372036854775808.0)
        XCTAssertEqual(json[1] as? Double, -9223372036854775809.0)
        XCTAssertEqual(json[2] as? Double, 1e19)
        XCTAssertEqual(json[3] as? Double, -1e19)
        XCTAssertEqual(json[4] as? Double, 1e300)
    }

    func testNumbersBeyondDoubleRange() {
        // would otherwise be parsed as ±infinity and silently written as null
        let inputs = [
            "[1e400]", "[-1e400]",                                  // exponent overflow
            "[1.8e308]", "[-1.8e308]",                              // just above Double.greatestFiniteMagnitude
            "[1" + String(repeating: "0", count: 400) + "]",        // integer literal overflow
            "[-1" + String(repeating: "0", count: 400) + "]",
            "{\"a\":{\"b\":[1E+400]}}",                             // nested
        ]
        for input in inputs {
            XCTAssertThrowsError(try JSON.parse(string: input), input) { error in
                XCTAssertEqual(error as? SerializationError, SerializationError.invalidJSON)
            }
        }
    }

    func testLargestFiniteNumbers() {
        let input = """
[1.7976931348623157e308, -1.7976931348623157e308, 1e308, 1\(String(repeating: "0", count: 300))]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }

        XCTAssertEqual(json[0] as? Double, Double.greatestFiniteMagnitude)
        XCTAssertEqual(json[1] as? Double, -Double.greatestFiniteMagnitude)
        XCTAssertEqual(json[2] as? Double, 1e308)
        XCTAssertEqual(json[3] as? Double, 1e300)
        // serializing keeps the numbers
        XCTAssertFalse(json.toJSONString().contains("null"), json.toJSONString())
        XCTAssertEqual((try? JSON.parse(string: json.toJSONString()))?[0] as? Double, Double.greatestFiniteMagnitude)
    }
}
