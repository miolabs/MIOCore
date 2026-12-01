//
//  Defaults.swift
//  MIOCoreWasmFoundation
//
//  Swift Foundation for the web: Foundation's own formatters and locale data, exported to
//  WebAssembly with @Export (MIOCoreMacros). A web app links this library into its single
//  wasm module, so Foundation (and ICU) ships once, and calls it through the generated
//  JavaScript class (js/MIOFoundationWasm.js).
//
//  Objects live here and JavaScript holds a handle to each: `…Create` returns it, the other
//  calls take it and `…Release` frees it. Properties travel as JSON, with the names
//  Foundation gives them.
//
//  A wasm module knows nothing about the browser, so the page tells it the user's locale
//  and time zone once at start (`setDefaultLocale`, `setDefaultTimeZone`). Objects created
//  with no locale / time zone of their own use those.
//

import Foundation
import MIOCoreMacros
#if os(WASI)
import MIOCoreWasm
#endif

struct FoundationExportError: Error, CustomStringConvertible {
    let description: String
}

nonisolated(unsafe) var defaultLocale = Locale( identifier: "en_US_POSIX" )
nonisolated(unsafe) var defaultTimeZone = TimeZone( identifier: "UTC" )!

/// One table of live objects per exported class.
struct HandleTable<T> {
    private var objects: [Int:T] = [:]
    private var next = 1
    let name: String

    init ( _ name: String ) { self.name = name }

    mutating func insert ( _ object: T ) -> Int {
        let handle = next
        next += 1
        objects[ handle ] = object
        return handle
    }

    func get ( _ handle: Int ) throws -> T {
        guard let o = objects[ handle ] else { throw FoundationExportError( description: "No \( name ) with handle \( handle )" ) }
        return o
    }

    mutating func remove ( _ handle: Int ) { objects.removeValue( forKey: handle ) }

    var count: Int { objects.count }
}

func locale ( _ identifier: String? ) -> Locale {
    guard let identifier = identifier, !identifier.isEmpty else { return defaultLocale }
    return Locale( identifier: identifier )
}

func timeZone ( _ identifier: String ) throws -> TimeZone {
    guard let zone = TimeZone( identifier: identifier ) else { throw FoundationExportError( description: "Unknown time zone '\( identifier )'" ) }
    return zone
}

/// JavaScript dates are milliseconds since 1970.
func date ( milliseconds: Double ) -> Date { Date( timeIntervalSince1970: milliseconds / 1000 ) }
func milliseconds ( _ date: Date? ) -> Double { date.map { ( $0.timeIntervalSince1970 * 1000 ).rounded( ) } ?? .nan }

/// The locale of objects created without one, e.g. "es_ES" (the page's language and the
/// business' region).
@Export( "mio_set_default_locale" )
func setDefaultLocale ( _ identifier: String ) {
    defaultLocale = Locale( identifier: identifier )
}

/// The time zone of objects created without one: the browser's IANA zone
/// (`Intl.DateTimeFormat().resolvedOptions().timeZone`). Throws when Foundation doesn't know it.
@Export( "mio_set_default_time_zone" )
func setDefaultTimeZone ( _ identifier: String ) throws {
    // Kept here and given to each new object: Foundation's own default zone can't be set in WASI
    defaultTimeZone = try timeZone( identifier )
}

/// The live objects per class, to check a page releases what it creates.
@Export( "mio_foundation_live_objects" )
func liveObjects ( ) -> [String:Int] {
    [ "NumberFormatter": numberFormatters.count, "DateFormatter": dateFormatters.count, "ISO8601DateFormatter": iso8601DateFormatters.count ]
}
