# MIOCoreWasmFoundation

Swift Foundation for the web. A web app links this library into its WebAssembly module and JavaScript gets Foundation's own `NumberFormatter`, `DateFormatter`, `ISO8601DateFormatter` and `Locale`, with the locale data (ICU) that comes inside the module. Nothing is reimplemented: the text is whatever Foundation gives for the locale and style.

It builds on **MIOCoreWasm** (the memory and string convention with JavaScript) and on MIOCoreMacros' `@Export`, which writes the WebAssembly wrappers and the JavaScript class.

| | |
|---|---|
| `*.swift` | The exported functions. Plain Swift, so they build and are tested on every platform; the wrappers exist only for WASI. |
| `js/MIOFoundationWasm.js`, `.d.ts` | The JavaScript class, generated from the `@Export` functions. A web app serves it next to its `.wasm` and `miowasm.js`. |
| `ts/` | For apps written with MIOJSLibs (TypeScript without modules): `Foundation` holds the module's functions, the locale and its first weekday; `NumberFormatter` and `DateFormatter` are Foundation's classes with their properties and Objective-C method names, and are `MIOFormatter`s, so text fields take them. The app copies the folder into its sources. |

## Use

```swift
// Package.swift of the app's WebAssembly module
.product( name: "MIOCoreWasm", package: "MIOCore" ),
.product( name: "MIOCoreWasmFoundation", package: "MIOCore" ),

// main.swift
import MIOCoreWasmFoundation
```

```js
import { MIOWasm } from "./miowasm.js";
import { MIOFoundationWasm } from "./MIOFoundationWasm.js";

const F = new MIOFoundationWasm( await MIOWasm.instantiate( fetch( "App.wasm" ) ) );
F.setDefaultLocale( "es_ES" );
F.setDefaultTimeZone( Intl.DateTimeFormat().resolvedOptions().timeZone );

const currency = F.numberFormatterCreate();                      // a handle
F.numberFormatterSet( currency, { numberStyle: 2 } );            // NumberFormatter.Style.currency
F.numberFormatterString( currency, 1234567.891 );                // "1.234.567,89 €"
F.numberFormatterNumber( currency, "12,50 €" );                  // 12.5 (NaN when it isn't a number)

const date = F.dateFormatterCreate();
F.dateFormatterSet( date, { dateStyle: 1, timeStyle: 1 } );      // DateFormatter.Style.short
F.dateFormatterString( date, Date.now() );                       // "26/11/26, 15:05"
F.dateFormatterDate( date, "26/11/26, 15:05" );                  // milliseconds (NaN when it isn't a date)
```

In a MIOJSLibs app, with `ts/` in its sources:

```ts
Foundation.install(new MIOFoundationWasm(wasm));   // once, before the app starts
Foundation.setLocale("es_ES");                     // again when the locale changes

let f = new NumberFormatter();
f.init();
f.numberStyle = NumberFormatter.Style.currency;
f.stringFromNumber(1234.5);                        // "1234,50 €"
Foundation.firstWeekday;                           // 1: Monday (0 is Sunday, as Date.getDay())
```

`Foundation.setLocale` also gives MIOJSLibs' calendar views the locale's first weekday.

Objects live in the module and JavaScript holds a handle: `…Create` returns it, `…Release` frees it. Properties are set and read as an object with Foundation's names (`…Set`, `…Properties`); enums are their raw values. Dates cross as milliseconds since 1970. A call with an unknown handle or value throws.

The module knows nothing about the browser, so the page sets the default locale and time zone once; objects created without their own use them.

## What differs from Foundation on Apple platforms

The module runs swift-corelibs-foundation in WASI. Four things there don't work as on a Mac, and are handled here so the results are the same:

- **Time zones.** A `DateFormatter` can't hold a regional time zone (CoreFoundation needs the system's zoneinfo files and traps without them). Foundation's `TimeZone` does know every zone, so the formatter stays in GMT and dates are moved by the zone's offset. The text is the same wall-clock time, clock changes included. A pattern that prints the zone itself (`z`, `Z`, `O`…) says GMT. `ISO8601DateFormatter` only works in GMT; a regional zone throws.
- **`number(from:)`.** CoreFoundation's parser returns nil for "12.5" and can trap inside ICU. Text is read with Foundation's parse strategies instead (`Decimal.FormatStyle`), which know the formatter's locale, style, currency and multiplier, not custom separators, symbols or formats. They read leniently: "12,5" is fine for a currency formatter.
- **Fraction digits.** corelibs ignores `maximumFractionDigits` whenever `minimumFractionDigits` > 0. The digits are written into the formatter's format (`#,##0.00#### ¤`), which does honor both.
- **The process time zone** can't be set, so the default zone is kept here and given to each new formatter.

## Tests

`Tests/MIOCoreWasmFoundationTests` runs the functions on the host's Foundation. `Wasm/Foundation` builds a module with only this library and `test.mjs` checks, in Node, what Foundation gives in WebAssembly: styles per locale, rounding, parsing, time zones across clock changes, ISO 8601, locale data, handles and memory.

```bash
swift test --filter MIOCoreWasmFoundationTests

cd Wasm/Foundation
swiftly run swift build --swift-sdk swift-6.3.3-RELEASE_wasm -c release +6.3.3
node test.mjs
```

After changing an `@Export` function, write the JavaScript class again:

```bash
swift package --allow-writing-to-package-directory wasm-bindings --target MIOCoreWasmFoundation --class MIOFoundationWasm --output Sources/MIOCoreWasmFoundation/js/MIOFoundationWasm.js
```
