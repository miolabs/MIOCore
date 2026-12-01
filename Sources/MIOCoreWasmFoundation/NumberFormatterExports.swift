//
//  NumberFormatterExports.swift
//  MIOCoreWasmFoundation
//
//  Foundation's NumberFormatter for JavaScript.
//

import Foundation
import MIOCoreMacros
#if os(WASI)
import MIOCoreWasm
#endif

nonisolated(unsafe) var numberFormatters = HandleTable<ConfiguredNumberFormatter>( "NumberFormatter" )

/// NumberFormatter's properties, by their Foundation names. Enums travel as raw values
/// (`numberStyle`: NumberFormatter.Style, `roundingMode`: NumberFormatter.RoundingMode).
/// Setting: only the keys present change. Reading: all of them, as the formatter resolved them.
struct NumberFormatterProperties: Codable {
    var locale: String?
    var numberStyle: Int?
    var minimumFractionDigits: Int?
    var maximumFractionDigits: Int?
    var minimumIntegerDigits: Int?
    var maximumIntegerDigits: Int?
    var usesGroupingSeparator: Bool?
    var groupingSize: Int?
    var groupingSeparator: String?
    var decimalSeparator: String?
    var currencyCode: String?
    var currencySymbol: String?
    var currencyDecimalSeparator: String?
    var currencyGroupingSeparator: String?
    var percentSymbol: String?
    var minusSign: String?
    var plusSign: String?
    var positiveFormat: String?
    var negativeFormat: String?
    var positivePrefix: String?
    var positiveSuffix: String?
    var negativePrefix: String?
    var negativeSuffix: String?
    var multiplier: Double?
    var roundingMode: Int?
    var isLenient: Bool?
}

/// A NumberFormatter and what was asked of it.
final class ConfiguredNumberFormatter {
    let formatter = NumberFormatter( )
    /// Fraction digits were set (they are not just the style's own)
    var hasFractionDigits = false

    init ( locale: Locale ) { formatter.locale = locale }

    /// Locale first, then the style (it resets the digits and symbols), then everything else.
    func apply ( _ p: NumberFormatterProperties ) throws {
        let f = formatter
        #if !canImport(Darwin)
        // A format kept from the previous locale or style would win over the new one
        if ( p.locale != nil || p.numberStyle != nil ) && hasFractionDigits && p.positiveFormat == nil {
            f.positiveFormat = nil
            f.negativeFormat = nil
        }
        #endif
        if let v = p.locale { f.locale = Locale( identifier: v ) }
        if let v = p.numberStyle {
            guard let style = NumberFormatter.Style( rawValue: UInt( v ) ) else { throw FoundationExportError( description: "Unknown NumberFormatter.Style \( v )" ) }
            f.numberStyle = style
        }
        if let v = p.positiveFormat { f.positiveFormat = v }
        if let v = p.negativeFormat { f.negativeFormat = v }
        if let v = p.minimumIntegerDigits { f.minimumIntegerDigits = v }
        if let v = p.maximumIntegerDigits { f.maximumIntegerDigits = v }
        if let v = p.minimumFractionDigits { f.minimumFractionDigits = v; hasFractionDigits = true }
        if let v = p.maximumFractionDigits { f.maximumFractionDigits = v; hasFractionDigits = true }
        if let v = p.usesGroupingSeparator { f.usesGroupingSeparator = v }
        if let v = p.groupingSize { f.groupingSize = v }
        if let v = p.groupingSeparator { f.groupingSeparator = v }
        if let v = p.decimalSeparator { f.decimalSeparator = v }
        if let v = p.currencyCode { f.currencyCode = v }
        if let v = p.currencySymbol { f.currencySymbol = v }
        if let v = p.currencyDecimalSeparator { f.currencyDecimalSeparator = v }
        if let v = p.currencyGroupingSeparator { f.currencyGroupingSeparator = v }
        if let v = p.percentSymbol { f.percentSymbol = v }
        if let v = p.minusSign { f.minusSign = v }
        if let v = p.plusSign { f.plusSign = v }
        if let v = p.positivePrefix { f.positivePrefix = v }
        if let v = p.positiveSuffix { f.positiveSuffix = v }
        if let v = p.negativePrefix { f.negativePrefix = v }
        if let v = p.negativeSuffix { f.negativeSuffix = v }
        if let v = p.multiplier { f.multiplier = NSNumber( value: v ) }
        if let v = p.roundingMode {
            guard let mode = NumberFormatter.RoundingMode( rawValue: UInt( v ) ) else { throw FoundationExportError( description: "Unknown NumberFormatter.RoundingMode \( v )" ) }
            f.roundingMode = mode
        }
        if let v = p.isLenient { f.isLenient = v }
        #if !canImport(Darwin)
        // swift-corelibs-foundation ignores `maximumFractionDigits` whenever
        // `minimumFractionDigits` > 0 (2…6 digits print as the style's default). The format
        // does carry both, so they are written into it: "#,##0.00 ¤" → "#,##0.00#### ¤".
        if hasFractionDigits && p.positiveFormat == nil, let format = f.positiveFormat {
            f.positiveFormat = NumberFormatter.format( format, minimumFractionDigits: f.minimumFractionDigits, maximumFractionDigits: f.maximumFractionDigits )
        }
        #endif
    }
}

extension NumberFormatter {

    /// `format` with its fraction digits replaced: `minimum` zeros and "#" up to `maximum`.
    static func format ( _ format: String, minimumFractionDigits minimum: Int, maximumFractionDigits maximum: Int ) -> String {
        let chars = Array( format )
        // The number is the first run of # , 0 and its optional .00##
        guard let start = chars.firstIndex( where: { $0 == "#" || $0 == "0" } ) else { return format }
        var integerEnd = start
        while integerEnd < chars.count, "#,0".contains( chars[ integerEnd ] ) { integerEnd += 1 }
        var end = integerEnd
        if end < chars.count, chars[ end ] == "." {
            end += 1
            while end < chars.count, "0#".contains( chars[ end ] ) { end += 1 }
        }
        let minimum = max( minimum, 0 ), maximum = max( maximum, minimum )
        var fraction = ""
        if maximum > 0 { fraction = "." + String( repeating: "0", count: minimum ) + String( repeating: "#", count: maximum - minimum ) }
        return String( chars[ ..<integerEnd ] ) + fraction + String( chars[ end... ] )
    }

    var properties: NumberFormatterProperties {
        NumberFormatterProperties(
            locale: locale.identifier,
            numberStyle: Int( numberStyle.rawValue ),
            minimumFractionDigits: minimumFractionDigits,
            maximumFractionDigits: maximumFractionDigits,
            minimumIntegerDigits: minimumIntegerDigits,
            maximumIntegerDigits: maximumIntegerDigits,
            usesGroupingSeparator: usesGroupingSeparator,
            groupingSize: groupingSize,
            groupingSeparator: groupingSeparator,
            decimalSeparator: decimalSeparator,
            currencyCode: currencyCode,
            currencySymbol: currencySymbol,
            currencyDecimalSeparator: currencyDecimalSeparator,
            currencyGroupingSeparator: currencyGroupingSeparator,
            percentSymbol: percentSymbol,
            minusSign: minusSign,
            plusSign: plusSign,
            positiveFormat: positiveFormat,
            negativeFormat: negativeFormat,
            positivePrefix: positivePrefix,
            positiveSuffix: positiveSuffix,
            negativePrefix: negativePrefix,
            negativeSuffix: negativeSuffix,
            multiplier: multiplier?.doubleValue,
            roundingMode: Int( roundingMode.rawValue ),
            isLenient: isLenient
        )
    }
}

extension NumberFormatter {

    /// `number(from:)` through Foundation's parse strategies (Decimal.FormatStyle). They read
    /// text like the formatter does, but only know its locale, style, currency and multiplier:
    /// custom separators, symbols and formats are not used, and they always read leniently
    /// ("12,5" is fine for a currency formatter; strict reading stops at the first surprise
    /// and keeps what it had).
    func numberWithParseStrategy ( from text: String ) -> Decimal? {
        let l: Locale = locale ?? defaultLocale
        var value: Decimal?
        // What the strategy already divides by (percent: 100)
        var scale: Decimal = 1
        switch numberStyle {
        case .currency, .currencyISOCode, .currencyPlural, .currencyAccounting:
            value = try? Decimal( text, format: .currency( code: currencyCode ?? "" ).locale( l ), lenient: true )
        case .percent:
            value = try? Decimal( text, format: .percent.locale( l ), lenient: true )
            scale = 100
        default:
            value = try? Decimal( text, format: .number.locale( l ), lenient: true )
        }
        let m = multiplier?.decimalValue ?? scale
        if m != 0, m != scale { value = value.map { $0 * scale / m } }
        return value
    }

    func double ( from text: String ) -> Double? {
        #if os(WASI)
        // CoreFoundation's number parsing fails in WASI (nil for "12.5", and it can trap
        // inside ICU), so the text goes through the parse strategies there. The decimal
        // becomes a Double through its text: 0.07 stays 0.07.
        return numberWithParseStrategy( from: text ).flatMap { Double( $0.description ) }
        #else
        return number( from: text )?.doubleValue
        #endif
    }
}

/// A new NumberFormatter in `locale` (null / "": the default locale). Returns its handle.
@Export( "mio_nf_create" )
func numberFormatterCreate ( locale identifier: String? = nil ) -> Int {
    numberFormatters.insert( ConfiguredNumberFormatter( locale: locale( identifier ) ) )
}

@Export( "mio_nf_release" )
func numberFormatterRelease ( _ handle: Int ) {
    numberFormatters.remove( handle )
}

/// Sets the properties present in `properties` ({ numberStyle: 2, minimumFractionDigits: 2 }).
@Export( "mio_nf_set" )
func numberFormatterSet ( _ handle: Int, _ properties: NumberFormatterProperties ) throws {
    try numberFormatters.get( handle ).apply( properties )
}

/// Every property as the formatter has it now (the locale's separators, symbols, digits…).
@Export( "mio_nf_properties" )
func numberFormatterProperties ( _ handle: Int ) throws -> NumberFormatterProperties {
    try numberFormatters.get( handle ).formatter.properties
}

/// `string(from:)`.
@Export( "mio_nf_string" )
func numberFormatterString ( _ handle: Int, _ value: Double ) throws -> String {
    try numberFormatters.get( handle ).formatter.string( from: NSNumber( value: value ) ) ?? ""
}

/// `string(from:)` of an exact decimal written as text ("1234.5678"), for values that don't
/// fit a JavaScript number. null when it isn't a number.
@Export( "mio_nf_string_decimal" )
func numberFormatterStringFromDecimal ( _ handle: Int, _ value: String ) throws -> String? {
    guard let decimal = Decimal( string: value, locale: Locale( identifier: "en_US_POSIX" ) ) else { return nil }
    return try numberFormatters.get( handle ).formatter.string( from: NSDecimalNumber( decimal: decimal ) )
}

/// `number(from:)`; NaN when the text isn't a number for this formatter.
@Export( "mio_nf_number" )
func numberFormatterNumber ( _ handle: Int, _ text: String ) throws -> Double {
    try numberFormatters.get( handle ).formatter.double( from: text ) ?? .nan
}
