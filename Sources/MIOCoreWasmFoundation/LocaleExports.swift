//
//  LocaleExports.swift
//  MIOCoreWasmFoundation
//
//  Foundation's Locale for JavaScript: what a locale identifier means.
//

import Foundation
import MIOCoreMacros
#if os(WASI)
import MIOCoreWasm
#endif

struct LocaleProperties: Codable {
    var identifier: String
    var languageCode: String?
    var regionCode: String?
    var scriptCode: String?
    var decimalSeparator: String?
    var groupingSeparator: String?
    var currencyCode: String?
    var currencySymbol: String?
    var usesMetricSystem: Bool
    var calendar: String
    var firstWeekday: Int
    /// The locale's own name, in itself ("español (España)")
    var localizedName: String?
}

/// The properties of a locale (null / "": the default locale).
@Export( "mio_locale_properties" )
func localeProperties ( _ identifier: String? = nil ) -> LocaleProperties {
    let l = locale( identifier )
    let ns = l as NSLocale
    return LocaleProperties(
        identifier: l.identifier,
        languageCode: ns.object( forKey: .languageCode ) as? String,
        regionCode: ns.object( forKey: .countryCode ) as? String,
        scriptCode: ns.object( forKey: .scriptCode ) as? String,
        decimalSeparator: l.decimalSeparator,
        groupingSeparator: l.groupingSeparator,
        currencyCode: ns.object( forKey: .currencyCode ) as? String,
        currencySymbol: l.currencySymbol,
        usesMetricSystem: ( ns.object( forKey: .usesMetricSystem ) as? Bool ) ?? true,
        calendar: "\( l.calendar.identifier )",
        firstWeekday: l.calendar.firstWeekday,
        localizedName: l.localizedString( forIdentifier: l.identifier )
    )
}

/// The name of a locale identifier, language, region or currency code in `locale`
/// (`kind`: "identifier", "language", "region", "currency"). null when it has none.
@Export( "mio_locale_localized_string" )
func localeLocalizedString ( _ kind: String, _ code: String, locale identifier: String? = nil ) throws -> String? {
    let l = locale( identifier )
    switch kind {
    case "identifier": return l.localizedString( forIdentifier: code )
    case "language": return l.localizedString( forLanguageCode: code )
    case "region": return l.localizedString( forRegionCode: code )
    case "currency": return l.localizedString( forCurrencyCode: code )
    default: throw FoundationExportError( description: "Unknown locale name kind '\( kind )'" )
    }
}
