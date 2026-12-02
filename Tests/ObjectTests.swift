//
//  ObjectTests.swift
//  TisanderTests
//
//  Created by Mike Bignell on 26/06/2018.
//  Copyright © 2018 Mike Bignell. All rights reserved.
//

import XCTest
@testable import Tisander

class ObjectTests: TisanderTest {
    func testEmptySet() {
        let input = """
{}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual((json as? [JSON.ObjectElement])?.count, 0)
    }
    
    func testNestedEmptySet() {
        let input = """
[{}]
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual((json as? [JSON.ArrayElement])?.count, 1)
        XCTAssert(json[0] is [JSON.ObjectElement])
    }
    
    func testOneElementSet() {
        let input = """
{"a":1}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json["a"] as? Int, 1)
    }
    
    func testOneElementSetWithSpaces() {
        let input = """
{ "a" : 1 }
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json["a"] as? Int, 1)
    }
    
    func testArraySetElement() {
        let input = """
{"a":[]}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssert(json["a"] is [JSON.ArrayElement])
    }
    
    func testUnterminatedSet() {
        let input = """
{
"""
        do {
            _ = try JSON.parse(string: input)
            XCTFail()
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.unterminatedObject)
        }
    }
    
    func testUnterminatedSetWithKey() {
        let input = """
{"a"
"""
        do {
            _ = try JSON.parse(string: input)
            XCTFail()
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidJSON)
        }
    }
    
    func testUnterminatedSetWithKeyAndColon() {
        let input = """
{"a":
"""
        do {
            _ = try JSON.parse(string: input)
            XCTFail()
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.unexpectedEndOfFile)
        }
    }
    
    func testUnterminatedSetWithKeyAndValue() {
        let input = """
{"a":1
"""
        do {
            _ = try JSON.parse(string: input)
            XCTFail()
        } catch let e {
            XCTAssertEqual(e as? SerializationError, SerializationError.invalidJSON)
        }
    }
    
    func testCarriageReturnWhitespace() {
        let input = "{\r\n\t\"a\": \"b\",\r\n\t\"c\": [1,\r2]\r\n}\r\n"
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        XCTAssertEqual(json.keys ?? [], ["a", "c"])
        XCTAssertEqual(json["a"] as? String, "b")
        XCTAssertEqual(json["c"]?[1] as? Int, 2)
    }
    
    func testModifyObject() {
        let input = """
{"a":1,"b":2,"c":3}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        guard var object = json as? JSONObject else { XCTFail(); return }
        XCTAssertTrue(object.has("b"))
        XCTAssertFalse(object.has("d"))
        
        object.set("a", "x") // existing key keeps its position
        object.set("d", JSON.NULL()) // new key is appended
        object.removeValue(forKey: "b")
        
        XCTAssertEqual(object.keys ?? [], ["a", "c", "d"])
        XCTAssertEqual(object["a"] as? String, "x")
        XCTAssertEqual(object.toJSONString(), "{\"a\":\"x\",\"c\":3,\"d\":null}")
    }
    
    func testModifyNested() {
        let input = """
{"entries":[{"id":1,"title":"a"}]}
"""
        var json: Value
        do { json = try JSON.parse(string: input) } catch let e { XCTFail((e as? SerializationError)?.rawValue ?? "Unknown exception"); return }
        
        guard var object = json as? JSONObject, var entries = object["entries"] as? JSONArray, var entry = entries[0].value as? JSONObject else { XCTFail(); return }
        
        // values are copied: modified values have to be written back
        entry.set("title", "b")
        entries[0].value = entry
        entries.append(value: [JSON.ObjectElement(key: "id", value: 2)])
        object.set("entries", entries)
        
        XCTAssertEqual(object.toJSONString(), "{\"entries\":[{\"id\":1,\"title\":\"b\"},{\"id\":2}]}")
        XCTAssertEqual(json.toJSONString(), input) // the parsed value is not modified
    }
    
    func testCreateObject() {
        let object = JSON.object(["z": 1, "a": "text", "m": JSON.NULL(), "nested": JSON.object(["b": true])])
        
        XCTAssertEqual(object.keys ?? [], ["z", "a", "m", "nested"])
        XCTAssertEqual(object.toJSONString(), "{\"z\":1,\"a\":\"text\",\"m\":null,\"nested\":{\"b\":true}}")
    }
    
    func testParseFoundationObject() {
        var json: Value
        do { json = try JSON.parse(object: ["id": 5, "filter": ["type": "a"], "list": [1, 2]]) } catch let e { XCTFail(e.localizedDescription); return }
        
        XCTAssertEqual(json["id"] as? Int, 5)
        XCTAssertEqual(json["filter"]?["type"] as? String, "a")
        XCTAssertEqual(json["list"]?[1] as? Int, 2)
    }

    func testParseInvalidFoundationObject() {
        // these would make JSONSerialization raise an exception instead of throwing an error
        let inputs: [Any] = [
            5, "text", true, NSNull(),       // top-level scalars
            ["value": Double.nan],           // number without JSON representation
            ["value": Double.infinity],
            [1: "a"],                        // non-string key
            ["date": Date()],                // unsupported type
        ]
        for input in inputs {
            XCTAssertThrowsError(try JSON.parse(object: input), "\(input)") { error in
                XCTAssertEqual(error as? SerializationError, SerializationError.invalidJSON)
            }
        }
    }
}
