//
//  ValueTests.swift
//  TisanderTests
//
//  Created by Mike Bignell on 26/06/2018.
//  Copyright © 2018 Mike Bignell. All rights reserved.
//

import XCTest
@testable import Tisander

class ValueTests: TisanderTest {
    func testKeys() {
        let input = """
{"1":null,"3":null,"2":null}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json.keys, ["1", "3", "2"])
    }
    
    func testObjectValues() {
        let input = """
{"1":3,"3":2,"2":1}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json.values as? [Int], [3, 2, 1])
    }
    
    func testArrayValues() {
        let input = """
[4,5,6]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json.values as? [Int], [4, 5, 6])
    }
    
    func testInvalidKeySubscript() {
        let input = """
[4,5,6]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertNil(json["a"])
    }
    
    func testInvalidArraySubscript() {
        let input = """
[4,5,6]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertNil(json[3])
    }
    
    func testTypeAccessors() {
        let input = """
{"object":{"a":1},"emptyObject":{},"array":[1],"emptyArray":[],"null":null,"int":1}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertNotNil(json["object"]?.asObject)
        XCTAssertNil(json["object"]?.asArray)
        XCTAssertNotNil(json["array"]?.asArray)
        XCTAssertNil(json["array"]?.asObject)
        
        // as? casts an empty array to any array type
        XCTAssertNotNil(json["emptyArray"] as? JSONObject)
        XCTAssertNotNil(json["emptyArray"]?.asArray)
        XCTAssertNil(json["emptyArray"]?.asObject)
        XCTAssertNotNil(json["emptyObject"]?.asObject)
        XCTAssertNil(json["emptyObject"]?.asArray)
        
        XCTAssertEqual(json["null"]?.isNull, true)
        XCTAssertEqual(json["int"]?.isNull, false)
        XCTAssertNil(json["int"]?.asObject)
    }
}
