# Tisander

[![Swift CI](https://github.com/mikezs/Tisander/actions/workflows/swift.yml/badge.svg?branch=master)](https://github.com/mikezs/Tisander/actions/workflows/swift.yml)
[![Documentation](https://mikezs.github.io/Tisander/badge.svg)](https://mikezs.github.io/Tisander)
[![SwiftPM](https://img.shields.io/badge/SwiftPM-5.7%2B-orange.svg)](https://swift.org)
[![MIT](https://img.shields.io/badge/License-MIT-red.svg)](https://opensource.org/licenses/MIT)

## Ordered JSON parser in pure Swift

I needed a JSON parser that has all of the items in dictionaries to be sorted to work around an issue where an existing API couldn't be changed to return objects in an array. In my quest to find this, I noticed almost all parsers used `JSONSerialization` from Apple to create their dictionaries and the dictionaries (quite correctly) has no order, but it was not consistent. Different platforms (simulator vs device) would give different orders and this is not something I could accept in my work.

Tisander parses JSON into a `Value`. Objects are represented as `JSONObject` and arrays as `JSONArray`. Use a `String` subscript for object members or an `Int` subscript for array elements, then cast scalar values to their Swift types. An object's `keys` are returned in the order they appeared in the JSON, including in nested objects.

## Installing

### Swift Package Manager

Tisander 2.0.0 requires Swift 5.7 or later.
In Xcode, choose **File → Add Package Dependencies**, enter `https://github.com/mikezs/Tisander.git`, set the minimum version to `2.0.0`, and add the `Tisander` product to your target.

For a Swift package, add the dependency to `Package.swift` and include its product in your target's dependencies.

```swift
.package(url: "https://github.com/mikezs/Tisander.git", from: "2.0.0")
```

```swift
.product(name: "Tisander", package: "Tisander")
```

Use `import Tisander` in your Swift files.

If you’re upgrading from Tisander 1.x, review the breaking changes before updating your dependency. [Tisander 2.0.0 release notes](https://github.com/mikezs/Tisander/releases/tag/2.0.0)

### CocoaPods (deprecated)

CocoaPods distribution for Tisander is deprecated as of 1.1.0. Use Swift Package Manager for new versions. Existing CocoaPods users can continue installing previously published versions as Trunk moves to read-only. [CocoaPods Trunk read-only announcement](https://blog.cocoapods.org/CocoaPods-Specs-Repo/)

To install the legacy CocoaPods release, add this to your Podfile.

```
pod 'Tisander', '~> 1.0'
```

### Manual

Copy `JSON.swift` file into your project. Or just import the framework. That's it. :)

## Usage

### Parse JSON Object

```swift
import Tisander

let jsonString = """
{
    "Monday": [
        {
            "title": "Test Driven Development",
            "speaker": "Jason Shapiro",
            "time": "9:00 AM"
        },
        {
            "title": "Java Tools",
            "speaker": "Jim White",
            "time": "9:00 AM"
        }
    ],
    "Tuesday": [
        {
            "title": "MongoDB",
            "speaker": "Davin Mickleson",
            "time": "1:00 PM"
        },
        {
            "title": "Debugging with Xcode",
            "speaker": "Jason Shapiro",
            "time": "1:00 PM"
        }
    ]
}
"""
```

Parse the string with `JSON.parse(string:)` and use optional chaining to read its values.

```swift
var parsedJSON: Value?

do {
    parsedJSON = try JSON.parse(string: jsonString)
} catch let error {
    print("Could not parse JSON because of error: \(error)")
}

let keys = parsedJSON?.keys
print(keys?.joined(separator: ", ") ?? "")

// Prints:
//  Monday, Tuesday

let mondayValues = parsedJSON?["Monday"]?.values

mondayValues?.forEach({ (day) in
    print((day["title"] as? String) ?? "")
})

// Prints:
//  Test Driven Development
//  Java Tools
```

Use `JSON.parse(data:)` for UTF-8 input. Both parsing methods expect an object or array at the top level. `asObject` and `asArray` distinguish empty objects from empty arrays, and `isNull` identifies a JSON `null`.

### Build and edit an ordered object

```swift
import Tisander

var settings = JSON.object(["theme": "light", "retries": 3])
settings.set("theme", "dark")
settings.set("enabled", true)
settings.removeValue(forKey: "retries")

print(settings.toJSONString())
// {"theme":"dark","enabled":true}
```

`set(_:_:)` keeps an existing key in place and appends a new key at the end. Use `toJSONData()` to get UTF-8 output or `append(value:)` to add an element to a `JSONArray`. `JSON.parse(object:)` accepts Foundation arrays and dictionaries. Use `JSON.object(_:)` when you need to specify the order of object keys.

## Authors

#### Tisander author:

[Mike Bignell](https://github.com/mikezs)

#### JSONSwift authors:

[Ankit Goel](https://github.com/ankit1ank)

[Kartik Yelchuru](https://github.com/buildAI)
