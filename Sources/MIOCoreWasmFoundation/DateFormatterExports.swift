//
//  DateFormatterExports.swift
//  MIOCoreWasmFoundation
//
//  Foundation's DateFormatter and ISO8601DateFormatter for JavaScript. Dates cross as
//  milliseconds since 1970 (`date.getTime()` / `new Date( ms )`).
//

import Foundation
import MIOCoreMacros
#if os(WASI)
import MIOCoreWasm
#endif

nonisolated(unsafe) var dateFormatters = HandleTable<ZonedDateFormatter>( "DateFormatter" )
nonisolated(unsafe) var iso8601DateFormatters = HandleTable<ISO8601DateFormatter>( "ISO8601DateFormatter" )

/// DateFormatter's properties, by their Foundation names. `dateStyle` / `timeStyle` are
/// DateFormatter.Style raw values. Setting: only the keys present change; `template` calls
/// `setLocalizedDateFormatFromTemplate`. Reading: all of them, plus the locale's symbols.
struct DateFormatterProperties: Codable {
    var locale: String?
    var timeZone: String?
    var dateStyle: Int?
    var timeStyle: Int?
    var dateFormat: String?
    var template: String?
    var isLenient: Bool?
    var doesRelativeDateFormatting: Bool?
    var amSymbol: String?
    var pmSymbol: String?
    // read only
    var monthSymbols: [String]?
    var shortMonthSymbols: [String]?
    var standaloneMonthSymbols: [String]?
    var weekdaySymbols: [String]?
    var shortWeekdaySymbols: [String]?
    var veryShortWeekdaySymbols: [String]?
    var firstWeekday: Int?
}

/// A DateFormatter and its time zone.
///
/// In WASI a DateFormatter can't hold a regional time zone: CoreFoundation builds its zones
/// from the system's zoneinfo files, which a browser doesn't have, and traps. Foundation's
/// own TimeZone does know every zone (from ICU), so there the formatter stays in GMT and
/// dates are moved by the zone's offset on the way in and out: same wall-clock text, except
/// that a pattern printing the zone itself ("z", "Z", "O"…) says GMT.
final class ZonedDateFormatter {
    let formatter = DateFormatter( )
    var timeZone: TimeZone {
        didSet {
            #if !os(WASI)
            formatter.timeZone = timeZone
            #endif
        }
    }

    init ( locale: Locale, timeZone: TimeZone ) {
        self.timeZone = timeZone
        formatter.locale = locale
        #if !os(WASI)
        formatter.timeZone = timeZone
        #endif
    }

    func string ( from date: Date ) -> String {
        #if os(WASI)
        return formatter.string( from: date.addingTimeInterval( TimeInterval( timeZone.secondsFromGMT( for: date ) ) ) )
        #else
        return formatter.string( from: date )
        #endif
    }

    func date ( from text: String ) -> Date? {
        #if os(WASI)
        // `wall` reads in GMT what the text says; the instant is that minus the zone's offset
        // at the instant itself (the second look settles the hours around a clock change)
        guard let wall = formatter.date( from: text ) else { return nil }
        let first = wall.addingTimeInterval( -TimeInterval( timeZone.secondsFromGMT( for: wall ) ) )
        return wall.addingTimeInterval( -TimeInterval( timeZone.secondsFromGMT( for: first ) ) )
        #else
        return formatter.date( from: text )
        #endif
    }

    func apply ( _ p: DateFormatterProperties ) throws {
        let f = formatter
        if let v = p.locale { f.locale = Locale( identifier: v ) }
        if let v = p.timeZone { timeZone = try MIOCoreWasmFoundation.timeZone( v ) }
        if let v = p.dateStyle {
            guard let style = DateFormatter.Style( rawValue: UInt( v ) ) else { throw FoundationExportError( description: "Unknown DateFormatter.Style \( v )" ) }
            f.dateStyle = style
        }
        if let v = p.timeStyle {
            guard let style = DateFormatter.Style( rawValue: UInt( v ) ) else { throw FoundationExportError( description: "Unknown DateFormatter.Style \( v )" ) }
            f.timeStyle = style
        }
        if let v = p.dateFormat { f.dateFormat = v }
        if let v = p.template { f.setLocalizedDateFormatFromTemplate( v ) }
        if let v = p.isLenient { f.isLenient = v }
        if let v = p.doesRelativeDateFormatting { f.doesRelativeDateFormatting = v }
        if let v = p.amSymbol { f.amSymbol = v }
        if let v = p.pmSymbol { f.pmSymbol = v }
    }

    var properties: DateFormatterProperties {
        let f = formatter
        var calendar = Calendar( identifier: .gregorian )
        calendar.locale = f.locale
        return DateFormatterProperties(
            locale: f.locale.identifier,
            timeZone: timeZone.identifier,
            dateStyle: Int( f.dateStyle.rawValue ),
            timeStyle: Int( f.timeStyle.rawValue ),
            dateFormat: f.dateFormat,
            template: nil,
            isLenient: f.isLenient,
            doesRelativeDateFormatting: f.doesRelativeDateFormatting,
            amSymbol: f.amSymbol,
            pmSymbol: f.pmSymbol,
            monthSymbols: f.monthSymbols,
            shortMonthSymbols: f.shortMonthSymbols,
            standaloneMonthSymbols: f.standaloneMonthSymbols,
            weekdaySymbols: f.weekdaySymbols,
            shortWeekdaySymbols: f.shortWeekdaySymbols,
            veryShortWeekdaySymbols: f.veryShortWeekdaySymbols,
            firstWeekday: calendar.firstWeekday
        )
    }
}

/// A new DateFormatter in `locale` and `timeZone` (null / "": the defaults). Returns its handle.
@Export( "mio_df_create" )
func dateFormatterCreate ( locale identifier: String? = nil, timeZone zone: String? = nil ) throws -> Int {
    let z = try zone.flatMap { $0.isEmpty ? nil : try timeZone( $0 ) } ?? defaultTimeZone
    return dateFormatters.insert( ZonedDateFormatter( locale: locale( identifier ), timeZone: z ) )
}

@Export( "mio_df_release" )
func dateFormatterRelease ( _ handle: Int ) {
    dateFormatters.remove( handle )
}

/// Sets the properties present in `properties` ({ dateStyle: 1, timeStyle: 0 }).
@Export( "mio_df_set" )
func dateFormatterSet ( _ handle: Int, _ properties: DateFormatterProperties ) throws {
    try dateFormatters.get( handle ).apply( properties )
}

/// Every property as the formatter has it now (`dateFormat` is the pattern its styles gave),
/// and the locale's month and weekday names.
@Export( "mio_df_properties" )
func dateFormatterProperties ( _ handle: Int ) throws -> DateFormatterProperties {
    try dateFormatters.get( handle ).properties
}

/// `string(from:)`; `milliseconds` since 1970.
@Export( "mio_df_string" )
func dateFormatterString ( _ handle: Int, _ milliseconds: Double ) throws -> String {
    try dateFormatters.get( handle ).string( from: date( milliseconds: milliseconds ) )
}

/// `date(from:)` as milliseconds since 1970; NaN when the text isn't a date for this formatter.
@Export( "mio_df_date" )
func dateFormatterDate ( _ handle: Int, _ text: String ) throws -> Double {
    milliseconds( try dateFormatters.get( handle ).date( from: text ) )
}

// MARK: - ISO8601DateFormatter

/// A new ISO8601DateFormatter (GMT, `.withInternetDateTime`, as Foundation makes it).
@Export( "mio_iso_create" )
func iso8601DateFormatterCreate ( ) -> Int {
    iso8601DateFormatters.insert( ISO8601DateFormatter( ) )
}

@Export( "mio_iso_release" )
func iso8601DateFormatterRelease ( _ handle: Int ) {
    iso8601DateFormatters.remove( handle )
}

/// `formatOptions` (ISO8601DateFormatter.Options raw value; < 0 keeps it) and `timeZone`
/// (null keeps it). In WebAssembly the time zone can only be GMT: a regional zone throws
/// (CoreFoundation can't build one there).
@Export( "mio_iso_set" )
func iso8601DateFormatterSet ( _ handle: Int, formatOptions: Int = -1, timeZone zone: String? = nil ) throws {
    let f = try iso8601DateFormatters.get( handle )
    if formatOptions >= 0 { f.formatOptions = ISO8601DateFormatter.Options( rawValue: UInt( formatOptions ) ) }
    if let zone = zone {
        let z = try timeZone( zone )
        #if os(WASI)
        guard z.identifier == "GMT" || z.identifier == "UTC" else {
            throw FoundationExportError( description: "ISO8601DateFormatter can only use GMT in WebAssembly, not '\( zone )'" )
        }
        #else
        f.timeZone = z
        #endif
    }
}

@Export( "mio_iso_string" )
func iso8601DateFormatterString ( _ handle: Int, _ milliseconds: Double ) throws -> String {
    try iso8601DateFormatters.get( handle ).string( from: date( milliseconds: milliseconds ) )
}

/// Milliseconds since 1970; NaN when the text isn't an ISO 8601 date for these options.
@Export( "mio_iso_date" )
func iso8601DateFormatterDate ( _ handle: Int, _ text: String ) throws -> Double {
    milliseconds( try iso8601DateFormatters.get( handle ).date( from: text ) )
}
