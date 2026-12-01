import XCTest
import Foundation
@testable import MIOCoreWasmFoundation

// The exported functions are plain Swift, so they run here on the host's Foundation. Exact
// locale output (spaces, symbols) is checked in the wasm module itself: Wasm/Foundation/test.mjs.
final class FoundationExportsTests: XCTestCase {

    func testNumberFormatterStylesAndParsing ( ) throws {
        let h = numberFormatterCreate( locale: "es_ES" )
        defer { numberFormatterRelease( h ) }
        try numberFormatterSet( h, NumberFormatterProperties( numberStyle: Int( NumberFormatter.Style.decimal.rawValue ), minimumFractionDigits: 2, maximumFractionDigits: 2 ) )
        XCTAssertEqual( try numberFormatterString( h, 12345.678 ), "12.345,68" )
        XCTAssertEqual( try numberFormatterNumber( h, "12.345,68" ), 12345.68 )
        XCTAssertTrue( try numberFormatterNumber( h, "abc" ).isNaN )
        let p = try numberFormatterProperties( h )
        XCTAssertEqual( p.decimalSeparator, "," )
        XCTAssertEqual( p.groupingSeparator, "." )
        XCTAssertEqual( p.locale, "es_ES" )
    }

    func testNumberFormatterRoundingModeAndDecimalText ( ) throws {
        let h = numberFormatterCreate( locale: "en_US" )
        defer { numberFormatterRelease( h ) }
        try numberFormatterSet( h, NumberFormatterProperties( numberStyle: 1, minimumFractionDigits: 2, maximumFractionDigits: 2, roundingMode: Int( NumberFormatter.RoundingMode.halfUp.rawValue ) ) )
        XCTAssertEqual( try numberFormatterString( h, 2.665 ), "2.67" )
        XCTAssertEqual( try numberFormatterString( h, 126.9048 ), "126.90" )
        XCTAssertEqual( try numberFormatterStringFromDecimal( h, "1234.5" ), "1,234.50" )
        XCTAssertNil( try numberFormatterStringFromDecimal( h, "x" ) )
    }

    // What corelibs needs to honor a maximum next to a minimum
    func testFractionDigitsWrittenIntoAFormat ( ) {
        func f ( _ format: String, _ minimum: Int, _ maximum: Int ) -> String {
            NumberFormatter.format( format, minimumFractionDigits: minimum, maximumFractionDigits: maximum )
        }
        XCTAssertEqual( f( "#,##0.00 ¤", 2, 6 ), "#,##0.00#### ¤" )
        XCTAssertEqual( f( "¤#,##0.00", 2, 2 ), "¤#,##0.00" )
        XCTAssertEqual( f( "#,##0.###", 0, 0 ), "#,##0" )
        XCTAssertEqual( f( "#,##0 %", 2, 4 ), "#,##0.00## %" )
        XCTAssertEqual( f( "#,##0.00#", 2, 1 ), "#,##0.00" )
        XCTAssertEqual( f( "¤¤", 2, 2 ), "¤¤" )
    }

    func testFractionDigitRange ( ) throws {
        let h = numberFormatterCreate( locale: "en_US" )
        defer { numberFormatterRelease( h ) }
        try numberFormatterSet( h, NumberFormatterProperties( numberStyle: 2, minimumFractionDigits: 2, maximumFractionDigits: 6 ) )
        XCTAssertEqual( try numberFormatterString( h, 1234.5 ), "$1,234.50" )
        XCTAssertEqual( try numberFormatterString( h, -0.1234567 ), "-$0.123457" )
        try numberFormatterSet( h, NumberFormatterProperties( minimumFractionDigits: 0, maximumFractionDigits: 1 ) )
        XCTAssertEqual( try numberFormatterString( h, 1234.56 ), "$1,234.6" )
        try numberFormatterSet( h, NumberFormatterProperties( numberStyle: 1 ) )
        XCTAssertEqual( try numberFormatterString( h, 1234.56 ), "1,234.6" )
    }

    // A page changes the locale of formatters it already handed out
    func testLocaleChangesInPlace ( ) throws {
        let h = numberFormatterCreate( locale: "en_US" )
        defer { numberFormatterRelease( h ) }
        try numberFormatterSet( h, NumberFormatterProperties( numberStyle: 2, minimumFractionDigits: 2, maximumFractionDigits: 6 ) )
        XCTAssertEqual( try numberFormatterString( h, 1234.5 ), "$1,234.50" )
        try numberFormatterSet( h, NumberFormatterProperties( locale: "de_DE" ) )
        XCTAssertEqual( try numberFormatterString( h, 1234.5678 ).replacingOccurrences( of: "\u{a0}", with: " " ), "1.234,5678 €" )
        XCTAssertEqual( try numberFormatterProperties( h ).currencyCode, "EUR" )
    }

    // The path WebAssembly uses for number(from:)
    func testParseStrategyReadsLikeTheFormatter ( ) throws {
        func formatter ( _ locale: String, _ style: NumberFormatter.Style, multiplier: NSNumber? = nil ) -> NumberFormatter {
            let f = NumberFormatter( ); f.locale = Locale( identifier: locale ); f.numberStyle = style
            if let m = multiplier { f.multiplier = m }
            return f
        }
        XCTAssertEqual( formatter( "es_ES", .decimal ).numberWithParseStrategy( from: "1.234,56" ), Decimal( string: "1234.56" ) )
        XCTAssertEqual( formatter( "es_ES", .currency ).numberWithParseStrategy( from: "12,5" ), Decimal( string: "12.5" ) )
        XCTAssertEqual( formatter( "en_US", .currency ).numberWithParseStrategy( from: "$1,234.50" ), Decimal( string: "1234.5" ) )
        XCTAssertEqual( formatter( "es_ES", .percent ).numberWithParseStrategy( from: "12,5 %" ), Decimal( string: "0.125" ) )
        XCTAssertEqual( formatter( "es_ES", .percent, multiplier: 1 ).numberWithParseStrategy( from: "12,5" ), Decimal( string: "12.5" ) )
        XCTAssertEqual( formatter( "es_ES", .decimal ).numberWithParseStrategy( from: "0,07" ).flatMap { Double( $0.description ) }, 0.07 )
        XCTAssertNil( formatter( "es_ES", .decimal ).numberWithParseStrategy( from: "abc" ) )
        XCTAssertNil( formatter( "es_ES", .decimal ).numberWithParseStrategy( from: "" ) )
    }

    func testUnknownHandleThrows ( ) {
        XCTAssertThrowsError( try numberFormatterString( 999_999, 1 ) )
        XCTAssertThrowsError( try dateFormatterString( 999_999, 1 ) )
    }

    func testDateFormatterInItsTimeZone ( ) throws {
        let h = try dateFormatterCreate( locale: "en_US_POSIX", timeZone: "Europe/Madrid" )
        defer { dateFormatterRelease( h ) }
        try dateFormatterSet( h, DateFormatterProperties( dateFormat: "yyyy-MM-dd HH:mm:ss" ) )
        // 2026-07-01 10:00:00 UTC is 12:00 in Madrid (summer time)
        let ms = 1_782_900_000_000.0
        XCTAssertEqual( try dateFormatterString( h, ms ), "2026-07-01 12:00:00" )
        XCTAssertEqual( try dateFormatterDate( h, "2026-07-01 12:00:00" ), ms )
        XCTAssertTrue( try dateFormatterDate( h, "nope" ).isNaN )
        XCTAssertEqual( try dateFormatterProperties( h ).timeZone, "Europe/Madrid" )
    }

    func testDefaultsApplyToNewObjects ( ) throws {
        setDefaultLocale( "es_ES" )
        try setDefaultTimeZone( "Europe/Madrid" )
        XCTAssertThrowsError( try setDefaultTimeZone( "Nowhere/Nothing" ) )
        let n = numberFormatterCreate( )
        let d = try dateFormatterCreate( )
        defer { numberFormatterRelease( n ); dateFormatterRelease( d ) }
        XCTAssertEqual( try numberFormatterProperties( n ).locale, "es_ES" )
        let p = try dateFormatterProperties( d )
        XCTAssertEqual( p.locale, "es_ES" )
        XCTAssertEqual( p.timeZone, "Europe/Madrid" )
        XCTAssertEqual( p.monthSymbols?.first, "enero" )
        XCTAssertEqual( p.firstWeekday, 2 )
    }

    func testISO8601 ( ) throws {
        let h = iso8601DateFormatterCreate( )
        defer { iso8601DateFormatterRelease( h ) }
        XCTAssertEqual( try iso8601DateFormatterString( h, 1_782_900_000_000 ), "2026-07-01T10:00:00Z" )
        XCTAssertEqual( try iso8601DateFormatterDate( h, "2026-07-01T10:00:00Z" ), 1_782_900_000_000 )
        try iso8601DateFormatterSet( h, formatOptions: Int( ISO8601DateFormatter.Options.withFullDate.rawValue ) )
        XCTAssertEqual( try iso8601DateFormatterString( h, 1_782_900_000_000 ), "2026-07-01" )
    }

    func testLocaleProperties ( ) throws {
        let p = localeProperties( "es_ES" )
        XCTAssertEqual( p.languageCode, "es" )
        XCTAssertEqual( p.regionCode, "ES" )
        XCTAssertEqual( p.currencyCode, "EUR" )
        XCTAssertEqual( p.decimalSeparator, "," )
        XCTAssertEqual( try localeLocalizedString( "region", "ES", locale: "en_US" ), "Spain" )
        XCTAssertThrowsError( try localeLocalizedString( "planet", "ES" ) )
    }

    func testReleaseFreesTheObject ( ) throws {
        let before = liveObjects( )[ "NumberFormatter" ] ?? 0
        let h = numberFormatterCreate( locale: "es_ES" )
        XCTAssertEqual( liveObjects( )[ "NumberFormatter" ], before + 1 )
        numberFormatterRelease( h )
        XCTAssertEqual( liveObjects( )[ "NumberFormatter" ], before )
        XCTAssertThrowsError( try numberFormatterString( h, 1 ) )
    }
}
