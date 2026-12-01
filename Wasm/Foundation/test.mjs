// Swift Foundation from JavaScript, in Node: what MIOCoreWasmFoundation's formatters give in
// WebAssembly (with the ICU inside the module).
//
//   node test.mjs .build/release/FoundationModule.wasm

import { readFileSync, mkdirSync, copyFileSync } from "node:fs";

// The generated class imports miowasm.js from its own folder, as a web app serves them:
// put both side by side first.
const sources = new URL( "../../Sources/", import.meta.url ), js = new URL( ".build/js/", import.meta.url );
mkdirSync( js, { recursive: true } );
copyFileSync( new URL( "MIOCoreWasm/js/miowasm.js", sources ), new URL( "miowasm.js", js ) );
copyFileSync( new URL( "MIOCoreWasmFoundation/js/MIOFoundationWasm.js", sources ), new URL( "MIOFoundationWasm.js", js ) );
const { MIOFoundationWasm } = await import( new URL( "MIOFoundationWasm.js", js ).href );

const path = process.argv[ 2 ] ?? ".build/release/FoundationModule.wasm";
const F = await MIOFoundationWasm.instantiate( readFileSync( path ) );

let failed = 0, passed = 0;
function equal( actual, expected, what ) {
    if ( Object.is( actual, expected ) || JSON.stringify( actual ) === JSON.stringify( expected ) ) { passed++; return; }
    failed++;
    console.error( "FAIL " + what + "\n   expected " + JSON.stringify( expected ) + "\n   actual   " + JSON.stringify( actual ) );
}
function throws( fn, text, what ) {
    try { fn(); } catch ( e ) { equal( String( e.message ).includes( text ), true, what + " (" + e.message + ")" ); return; }
    failed++; console.error( "FAIL " + what + ": did not throw" );
}

const NBSP = " ", NNBSP = " ";
const Style = { none: 0, decimal: 1, currency: 2, percent: 3, currencyISOCode: 8 };
const DateStyle = { none: 0, short: 1, medium: 2, long: 3, full: 4 };
const halfUp = 6;

F.setDefaultLocale( "es_ES" );
F.setDefaultTimeZone( "Europe/Madrid" );
throws( () => F.setDefaultTimeZone( "Nowhere/Nothing" ), "Unknown time zone", "unknown default time zone" );

function numberFormatter( properties, locale = null ) {
    const h = F.numberFormatterCreate( locale );
    F.numberFormatterSet( h, properties );
    return h;
}
function dateFormatter( properties, locale = null, zone = null ) {
    const h = F.dateFormatterCreate( locale, zone );
    F.dateFormatterSet( h, properties );
    return h;
}

// --- NumberFormatter: the locale's own formats
{
    const currency = numberFormatter( { numberStyle: Style.currency } );
    equal( F.numberFormatterString( currency, 1234.5 ), "1234,50" + NBSP + "€", "es_ES currency: 4 digits are not grouped" );
    equal( F.numberFormatterString( currency, 1234567.891 ), "1.234.567,89" + NBSP + "€", "es_ES currency grouping" );
    equal( F.numberFormatterString( currency, -9.996 ), "-10,00" + NBSP + "€", "negative carry" );
    const p = F.numberFormatterProperties( currency );
    equal( [ p.locale, p.currencyCode, p.currencySymbol, p.decimalSeparator, p.groupingSeparator, p.minimumFractionDigits, p.maximumFractionDigits ]
         , [ "es_ES", "EUR", "€", ",", ".", 2, 2 ], "currency properties come from the locale" );

    equal( F.numberFormatterString( numberFormatter( { numberStyle: Style.currencyISOCode } ), 1234.5 ), "1234,50" + NBSP + "EUR", "ISO code currency" );
    equal( F.numberFormatterString( numberFormatter( { numberStyle: Style.currency }, "en_US" ), 1234.5 ), "$1,234.50", "en_US currency" );
    equal( F.numberFormatterString( numberFormatter( { numberStyle: Style.currency }, "de_DE" ), 1234.5 ), "1.234,50" + NBSP + "€", "de_DE groups 4 digits" );
    equal( F.numberFormatterString( numberFormatter( { numberStyle: Style.currency }, "es_GB" ), 1234.5 ), "1234.50" + NBSP + "£", "region decides currency and separators" );

    const decimal = numberFormatter( { numberStyle: Style.decimal, minimumFractionDigits: 0, maximumFractionDigits: 3 } );
    equal( F.numberFormatterString( decimal, 12345.6789 ), "12.345,679", "decimal" );
    equal( F.numberFormatterString( decimal, 0 ), "0", "zero" );
    equal( F.numberFormatterStringFromDecimal( decimal, "x" ), null, "decimal text that isn't a number" );

    const percent = numberFormatter( { numberStyle: Style.percent, multiplier: 1, minimumFractionDigits: 2, maximumFractionDigits: 4 } );
    equal( F.numberFormatterString( percent, 12.5 ), "12,50" + NBSP + "%", "percent with multiplier 1" );
    equal( F.numberFormatterString( numberFormatter( { numberStyle: Style.percent } ), 0.125 ), "12" + NBSP + "%", "percent as Foundation gives it" );
}

// --- NumberFormatter: rounding on the digits as written
{
    const bankers = numberFormatter( { numberStyle: Style.decimal, minimumFractionDigits: 2, maximumFractionDigits: 2 }, "en_US" );
    equal( [ 2.665, 2.675, 0.125 ].map( v => F.numberFormatterString( bankers, v ) ), [ "2.66", "2.68", "0.12" ], "half even is Foundation's default" );
    F.numberFormatterSet( bankers, { roundingMode: halfUp } );
    equal( [ 2.665, 2.675, 0.125, 88.9545, 126.9048, 1.005, 1.0049 ].map( v => F.numberFormatterString( bankers, v ) )
         , [ "2.67", "2.68", "0.13", "88.95", "126.90", "1.01", "1.00" ], "half up" );
}

// --- NumberFormatter: a range of fraction digits, and changing it
{
    const long = numberFormatter( { numberStyle: Style.currency, minimumFractionDigits: 2, maximumFractionDigits: 6, roundingMode: halfUp } );
    equal( [ 1234.5, -0.1234567, 2.665 ].map( v => F.numberFormatterString( long, v ) ), [ "1234,50" + NBSP + "€", "-0,123457" + NBSP + "€", "2,665" + NBSP + "€" ], "2 to 6 fraction digits" );
    const p = F.numberFormatterProperties( long );
    equal( [ p.minimumFractionDigits, p.maximumFractionDigits ], [ 2, 6 ], "fraction digit properties" );
    F.numberFormatterSet( long, { minimumFractionDigits: 0, maximumFractionDigits: 1 } );
    equal( F.numberFormatterString( long, 1234.56 ), "1234,6" + NBSP + "€", "fraction digits changed" );
    F.numberFormatterSet( long, { numberStyle: Style.decimal } );
    equal( F.numberFormatterString( long, 12345.56 ), "12.345,6", "style changed: the currency format is gone" );
    // A page changes the locale of formatters it already handed out
    const moving = numberFormatter( { numberStyle: Style.currency, minimumFractionDigits: 2, maximumFractionDigits: 6 }, "en_US" );
    equal( F.numberFormatterString( moving, 1234.5678 ), "$1,234.5678", "en_US before the locale changes" );
    F.numberFormatterSet( moving, { locale: "de_DE" } );
    equal( F.numberFormatterString( moving, 1234.5678 ), "1.234,5678" + NBSP + "€", "same formatter in de_DE: format, symbol and digits follow" );
    F.numberFormatterSet( moving, { numberStyle: Style.currencyISOCode } );
    equal( F.numberFormatterString( moving, 1234.5 ), "1.234,50" + NBSP + "EUR", "and with the ISO code style" );
    const jpy = numberFormatter( { numberStyle: Style.currency }, "ja_JP" );
    equal( F.numberFormatterProperties( jpy ).currencyCode, "JPY", "ja_JP currency" );
    const moved = dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.none }, "es_ES" );
    F.dateFormatterSet( moved, { locale: "en_US" } );
    equal( F.dateFormatterString( moved, Date.UTC( 2026, 10, 26, 14, 5 ) ), "11/26/26", "a date formatter's locale changes in place" );

    const percent = numberFormatter( { numberStyle: Style.percent, multiplier: 1, minimumFractionDigits: 2, maximumFractionDigits: 4 } );
    equal( [ 12.5, 12.123456, -7 ].map( v => F.numberFormatterString( percent, v ) ), [ "12,50" + NBSP + "%", "12,1235" + NBSP + "%", "-7,00" + NBSP + "%" ], "percent with 2 to 4 fraction digits" );
    equal( F.numberFormatterString( numberFormatter( { numberStyle: Style.decimal, minimumFractionDigits: 0, maximumFractionDigits: 0 } ), 1234567.5 ), "1.234.568", "no fraction digits" );
}

// --- NumberFormatter: number(from:)
{
    const decimal = numberFormatter( { numberStyle: Style.decimal } );
    const currency = numberFormatter( { numberStyle: Style.currency } );
    const percent = numberFormatter( { numberStyle: Style.percent, multiplier: 1 } );
    equal( [ "12,5", "1.234,56", "1234,56", "-3", " 7 ", "0,07" ].map( t => F.numberFormatterNumber( decimal, t ) ), [ 12.5, 1234.56, 1234.56, -3, 7, 0.07 ], "decimal parse" );
    equal( [ "12,5", "12,50 €", "12,50€", "1.234,56 €" ].map( t => F.numberFormatterNumber( currency, t ) ), [ 12.5, 12.5, 12.5, 1234.56 ], "currency parse, with or without symbol" );
    equal( [ "12,5", "12,5 %" ].map( t => F.numberFormatterNumber( percent, t ) ), [ 12.5, 12.5 ], "percent parse with multiplier 1" );
    equal( F.numberFormatterNumber( numberFormatter( { numberStyle: Style.percent } ), "12,5 %" ), 0.125, "percent parse as Foundation gives it" );
    equal( [ "abc", "", "€" ].map( t => Number.isNaN( F.numberFormatterNumber( decimal, t ) ) ), [ true, true, true ], "not a number is NaN" );
    equal( F.numberFormatterNumber( numberFormatter( { numberStyle: Style.decimal }, "en_US" ), "1,234.56" ), 1234.56, "en_US parse" );
    // Round trip
    for ( const v of [ 0, 1, -1, 0.01, 1234.56, 1234567.89, -99999.99 ] ) equal( F.numberFormatterNumber( currency, F.numberFormatterString( currency, v ) ), v, "round trip " + v );
}

// --- DateFormatter: styles, in the default (Europe/Madrid) and other zones
{
    const winter = Date.UTC( 2026, 10, 26, 14, 5, 9 ), summer = Date.UTC( 2026, 6, 1, 10, 0, 0 );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.none } ), winter ), "26/11/26", "es_ES short date" );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.short } ), winter ), "26/11/26, 15:05", "es_ES short date and time (UTC+1)" );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.short } ), summer ), "1/7/26, 12:00", "summer time (UTC+2)" );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.none, timeStyle: DateStyle.short } ), winter ), "15:05", "short time" );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.full, timeStyle: DateStyle.none } ), winter ), "jueves, 26 de noviembre de 2026", "full date" );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.medium, timeStyle: DateStyle.medium } ), winter ), "26 nov 2026, 15:05:09", "medium" );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.short }, "en_US", "America/New_York" ), winter ), "11/26/26, 9:05" + NNBSP + "AM", "en_US in New York" );
    equal( F.dateFormatterString( dateFormatter( { dateStyle: DateStyle.full, timeStyle: DateStyle.none }, "de_DE" ), winter ), "Donnerstag, 26. November 2026", "de_DE full date" );
    equal( F.dateFormatterString( dateFormatter( { dateFormat: "yyyy-MM-dd HH:mm:ss" }, "en_US_POSIX" ), winter ), "2026-11-26 15:05:09", "fixed format" );
    equal( F.dateFormatterString( dateFormatter( { template: "MMMMy" } ), winter ), "noviembre de 2026", "localized template" );

    const p = F.dateFormatterProperties( dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.short } ) );
    equal( [ p.locale, p.timeZone, p.dateFormat, p.firstWeekday, p.monthSymbols[ 0 ], p.shortWeekdaySymbols.length ]
         , [ "es_ES", "Europe/Madrid", "d/M/yy, H:mm", 2, "enero", 7 ], "date formatter properties" );
    throws( () => F.dateFormatterCreate( null, "Mars/Olympus" ), "Unknown time zone", "unknown time zone" );
}

// --- DateFormatter: date(from:)
{
    const date = dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.none } );
    const midnight = Date.UTC( 2026, 10, 25, 23, 0, 0 );   // 26/11/2026 00:00 in Madrid
    equal( [ "26/11/26", "26/11/2026", "26-11-2026", "26.11.2026" ].map( t => F.dateFormatterDate( date, t ) ), [ midnight, midnight, midnight, midnight ], "short date parse" );
    equal( [ "abc", "", "26/11" ].map( t => Number.isNaN( F.dateFormatterDate( date, t ) ) ), [ true, true, true ], "not a date is NaN" );

    const dateTime = dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.short } );
    equal( F.dateFormatterDate( dateTime, "26/11/26, 15:05" ), Date.UTC( 2026, 10, 26, 14, 5 ), "date and time parse" );
    equal( Number.isNaN( F.dateFormatterDate( dateTime, "26/11/26 15:05" ) ), true, "strict: the comma is part of the format" );
    F.dateFormatterSet( dateTime, { isLenient: true } );
    equal( F.dateFormatterDate( dateTime, "26/11/26 15:05" ), Date.UTC( 2026, 10, 26, 14, 5 ), "lenient: without the comma" );

    // The clock changes in Madrid: 29 March 02:00 → 03:00, 25 October 03:00 → 02:00
    const fixed = dateFormatter( { dateFormat: "yyyy-MM-dd HH:mm" }, "en_US_POSIX" );
    for ( const [ ms, text ] of [ [ Date.UTC( 2026, 2, 29, 0, 30 ), "2026-03-29 01:30" ], [ Date.UTC( 2026, 2, 29, 1, 30 ), "2026-03-29 03:30" ]
                               , [ Date.UTC( 2026, 9, 25, 1, 30 ), "2026-10-25 02:30" ], [ Date.UTC( 2026, 9, 25, 2, 30 ), "2026-10-25 03:30" ] ] ) {
        equal( F.dateFormatterString( fixed, ms ), text, "clock change: string of " + new Date( ms ).toISOString() );
        equal( F.dateFormatterDate( fixed, text ), ms, "clock change: date of " + text );
    }
}

// --- ISO8601DateFormatter
{
    const iso = F.iso8601DateFormatterCreate();
    const ms = Date.UTC( 2026, 6, 1, 10, 0, 0 );
    equal( F.iso8601DateFormatterString( iso, ms ), "2026-07-01T10:00:00Z", "ISO 8601 string" );
    equal( F.iso8601DateFormatterDate( iso, "2026-07-01T10:00:00Z" ), ms, "ISO 8601 date" );
    equal( F.iso8601DateFormatterDate( iso, "2026-07-01T12:00:00+02:00" ), ms, "ISO 8601 date with offset" );
    equal( Number.isNaN( F.iso8601DateFormatterDate( iso, "2026-07-01" ) ), true, "not for these options" );
    F.iso8601DateFormatterSet( iso, 275 );   // .withFullDate
    equal( F.iso8601DateFormatterString( iso, ms ), "2026-07-01", "ISO 8601 full date" );
    throws( () => F.iso8601DateFormatterSet( iso, -1, "Europe/Madrid" ), "only use GMT", "ISO 8601 regional zone" );
    F.iso8601DateFormatterRelease( iso );
}

// --- Locale
{
    const es = F.localeProperties();
    equal( [ es.identifier, es.languageCode, es.regionCode, es.currencyCode, es.currencySymbol, es.decimalSeparator, es.groupingSeparator, es.firstWeekday ]
         , [ "es_ES", "es", "ES", "EUR", "€", ",", ".", 2 ], "default locale" );
    const us = F.localeProperties( "en_US" );
    equal( [ us.currencyCode, us.decimalSeparator, us.usesMetricSystem, us.firstWeekday ], [ "USD", ".", false, 1 ], "en_US" );
    equal( [ F.localeLocalizedString( "region", "ES", "en_US" ), F.localeLocalizedString( "currency", "EUR" ), F.localeLocalizedString( "language", "de" ) ]
         , [ "Spain", "euro", "alemán" ], "localized names" );
    throws( () => F.localeLocalizedString( "planet", "ES" ), "Unknown locale name kind", "unknown name kind" );
}

// --- Handles
{
    throws( () => F.numberFormatterString( 999999, 1 ), "No NumberFormatter with handle", "unknown number formatter" );
    throws( () => F.dateFormatterString( 999999, 1 ), "No DateFormatter with handle", "unknown date formatter" );
    throws( () => F.numberFormatterSet( numberFormatter( {} ), { numberStyle: 999 } ), "Unknown NumberFormatter.Style", "unknown style" );
    const before = F.liveObjects().NumberFormatter;
    const h = F.numberFormatterCreate();
    F.numberFormatterRelease( h );
    equal( F.liveObjects().NumberFormatter, before, "release frees the formatter" );
}

// --- Memory stays flat over many calls
{
    const currency = numberFormatter( { numberStyle: Style.currency } ), date = dateFormatter( { dateStyle: DateStyle.short, timeStyle: DateStyle.short } );
    for ( let i = 0; i < 2000; i++ ) { F.numberFormatterString( currency, i * 1.37 ); F.dateFormatterString( date, 1.7e12 + i * 86400000 ); }
    const round = () => {
        for ( let i = 0; i < 50000; i++ ) {
            F.numberFormatterString( currency, i * 1.37 );
            F.dateFormatterString( date, 1.7e12 + i * 86400000 );
            if ( i % 10 == 0 ) { F.numberFormatterNumber( currency, "1.234,56 €" ); F.dateFormatterDate( date, "26/11/26, 15:05" ); }
        }
    };
    round();
    const size = F.wasm.memory.buffer.byteLength;
    const start = performance.now();
    for ( let i = 0; i < 4; i++ ) round();
    equal( F.wasm.memory.buffer.byteLength, size, "memory after 440,000 more calls" );
    console.log( "440,000 calls in " + Math.round( performance.now() - start ) + " ms" );
}

console.log( passed + " checks passed" + ( failed ? ", " + failed + " FAILED" : "" ) );
process.exit( failed ? 1 : 0 );
