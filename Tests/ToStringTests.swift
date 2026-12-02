//
//  ToStringTests.swift
//  TisanderTests
//
//  Created by Mike Bignell on 27/06/2018.
//  Copyright © 2018 Mike Bignell. All rights reserved.
//

import XCTest
@testable import Tisander

class ToStringTests: TisanderTest {
    func toString(input: String) -> String {
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return "" }
        
        return json.toJSONString()
    }
    
    func input(_ input: String, equals output: String) {
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json.toJSONString(), output)
    }
    
    func testEmptyString() {
        let input = """
[""]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testComplexString() {
        let input = """
["The quick fox jumps over the lazy dog"]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testBools() {
        let input = """
[true,false]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testInt() {
        let input = """
[0,1,-1]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testIntExponents() {
        self.input("[1e2,1.23e2,1e+2]", equals: "[100,123,100]")
    }
    
    func testDouble() {
        let input = """
[100.1,-100.1,0.0001,-0.001]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testDoubleExponents() {
        self.input("[10e-2]", equals: "[0.1]")
    }
    
    func testNull() {
        let input = """
[null,null]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testEmptyObject() {
        let input = """
{}
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testEmptyArray() {
        let input = """
[]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testObject() {
        let input = """
{"null":null,"int":1,"double":0.1,"array":[],"object":{}}
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testArrayOfEmptyArrays() {
        let input = """
[[],[],[]]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testArrayOfEmptyObjects() {
        let input = """
[{},{},{}]
"""
        XCTAssertEqual(toString(input: input), input)
    }
    
    func testEscapedString() {
        let input = """
["quote \\" backslash \\\\ newline \\n tab \\t cr \\r bs \\b ff \\f ctrl \\u0001 slash / unicode äö€😀"]
"""
        self.input(input, equals: """
["quote \\" backslash \\\\ newline \\n tab \\t cr \\r bs \\b ff \\f ctrl \\u0001 slash / unicode äö€😀"]
""")
    }
    
    func testEscapedKey() {
        self.input("{\"a\\\"b\":1}", equals: "{\"a\\\"b\":1}")
    }
    
    func testElementsInValuePosition() {
        // a key/value pair used as a value must not be written as a bare "key":value member
        let member = JSON.ObjectElement(key: "x", value: 1)
        let object = JSON.object(["a": member, "b": JSON.ArrayElement(value: 2), "c": 3])
        var array = JSONArray()
        array.append(value: member)

        XCTAssertEqual(member.toJSONString(), "{\"x\":1}")
        XCTAssertEqual(object.toJSONString(), "{\"a\":{\"x\":1},\"b\":2,\"c\":3}")
        XCTAssertEqual(array.toJSONString(), "[{\"x\":1}]")

        // the output must be valid JSON
        for value in [member, object, array] as [Value] {
            XCTAssertNoThrow(try JSON.parse(string: value.toJSONString()), value.toJSONString())
        }
    }

    func testRoundTrip() {
        // the output must be valid JSON which is parsed to the same values
        let input = """
{"text":"C:\\\\temp\\n\\"x\\"","list":["\\u20ac",1,2.5,true,null]}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        var reparsed: Value
        do { reparsed = try JSON.parse(string: json.toJSONString()) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(reparsed["text"] as? String, "C:\\temp\n\"x\"")
        XCTAssertEqual(reparsed["list"]?[0] as? String, "€")
        XCTAssertEqual(reparsed.toJSONString(), json.toJSONString())
        
        guard let foundation = (try? JSONSerialization.jsonObject(with: json.toJSONString().data(using: .utf8)!, options: [])) as? [String: Any] else {
            XCTFail("output is not valid JSON for JSONSerialization")
            return
        }
        XCTAssertEqual(foundation["text"] as? String, "C:\\temp\n\"x\"")
    }
    
    func testInfiniteDouble() {
        // literals beyond the Double range are rejected by the parser (NumberTests.testNumbersBeyondDoubleRange),
        // but non-finite values created in code have no JSON representation and are written as null
        var array = JSONArray()
        array.append(value: Double.infinity)
        array.append(value: -Double.infinity)
        array.append(value: Double.nan)
        XCTAssertEqual(array.toJSONString(), "[null,null,null]")
    }
    
    func testScalarValues() {
        // every value can be converted, not only objects and arrays
        let input = """
{"string":"a\\"b","int":1,"double":1.5,"bool":true,"null":null,"array":[1],"object":{"a":1}}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json["string"]?.toJSONString(), "\"a\\\"b\"")
        XCTAssertEqual(json["int"]?.toJSONString(), "1")
        XCTAssertEqual(json["double"]?.toJSONString(), "1.5")
        XCTAssertEqual(json["bool"]?.toJSONString(), "true")
        XCTAssertEqual(json["null"]?.toJSONString(), "null")
        XCTAssertEqual(json["array"]?.toJSONString(), "[1]")
        XCTAssertEqual(json["object"]?.toJSONString(), "{\"a\":1}")
    }
    
    func testToJSONData() {
        let input = """
{"a":"ä"}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json.toJSONData(), input.data(using: .utf8))
    }
}
