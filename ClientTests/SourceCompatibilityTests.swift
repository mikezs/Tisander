//
//  SourceCompatibilityTests.swift
//  Tisander
//
//  Compiles against Tisander the way a client module does: a plain (not @testable)
//  import, so only the public API is visible. If a change adds a requirement to
//  `Value` that existing conformers don't satisfy, this target stops compiling.
//

import XCTest
import Tisander

/// A custom value as existing clients declare it: no members, no serialization.
struct AppValue: Value {}

/// A custom value that opts in to serialization.
struct AppTimestamp: Value, JSONStringRepresentable {
    let iso8601: String

    func stringRepresentation() -> String {
        return iso8601.stringRepresentation()
    }
}

/// A custom element type: arrays of it are values, but have no JSON representation.
struct AppElement: JSONElement {}

final class SourceCompatibilityTests: XCTestCase {
    func testArrayOfCustomElementsSerializesAsNull() {
        let object = JSON.object(["list": [AppElement()]])

        XCTAssertEqual([AppElement()].toJSONString(), "null")
        XCTAssertEqual(object.toJSONString(), "{\"list\":null}")
    }


    func testPlainConformerGetsDefaultAccessors() {
        let value: Value = AppValue()

        XCTAssertNil(value["key"])
        XCTAssertNil(value[0])
        XCTAssertNil(value.keys)
        XCTAssertNil(value.values)
        XCTAssertFalse(value.isNull)
    }

    func testPlainConformerSerializesAsNull() {
        XCTAssertEqual(AppValue().toJSONString(), "null")

        var object = JSON.object(["a": 1])
        object.set("custom", AppValue())
        var array = JSONArray()
        array.append(value: AppValue())
        object.set("list", array)

        XCTAssertEqual(object.toJSONString(), "{\"a\":1,\"custom\":null,\"list\":[null]}")
    }

    func testOptInConformerSerializes() {
        let timestamp = AppTimestamp(iso8601: "2026-12-02T09:00:00Z")
        let object = JSON.object(["at": timestamp, "nested": JSON.object(["at": timestamp])])

        XCTAssertEqual(timestamp.toJSONString(), "\"2026-12-02T09:00:00Z\"")
        XCTAssertEqual(object.toJSONString(), "{\"at\":\"2026-12-02T09:00:00Z\",\"nested\":{\"at\":\"2026-12-02T09:00:00Z\"}}")
    }
}
