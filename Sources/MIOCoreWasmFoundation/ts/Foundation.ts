// Swift Foundation in a web app written with MIOJSLibs (TypeScript without modules).
// The app links MIOCoreWasmFoundation into its WebAssembly module, loads it before it
// starts and hands the generated class over:
//
//   Foundation.install(new MIOFoundationWasm(wasm));     // once, before any formatter
//   Foundation.setLocale("es_ES");                       // again whenever the locale changes
//
// NumberFormatter and DateFormatter (this folder) are Foundation's classes for the app.
// The app copies this folder and js/MIOFoundationWasm.d.ts (as a global class) into its
// sources.

class Foundation
{
    // The module's Foundation functions, called synchronously
    static wasm: MIOFoundationWasm = null;

    static install(wasm:MIOFoundationWasm) {
        Foundation.wasm = wasm;

        // The module knows nothing about the browser: tell it the user's time zone
        let zone = null;
        try { zone = Intl.DateTimeFormat().resolvedOptions().timeZone; } catch (e) {}
        if (zone != null && zone.length > 0) wasm.setDefaultTimeZone(zone);
        else console.warn("[Foundation] The browser gave no time zone: dates are shown in UTC");
    }

    // The locale of formatters created from now on, and the week of the calendars.
    // Call it after MIOLocale's current locale is set.
    static setLocale(identifier:string) {
        Foundation.wasm.setDefaultLocale(identifier);

        // Foundation counts weekdays from 1 (Sunday); Date.getDay() and NSCalendar from 0
        Foundation._firstWeekday = Foundation.wasm.localeProperties(identifier).firstWeekday - 1;

        // MIOJSLibs' calendar views ask the current locale's calendar, which only knows a
        // short list of countries: it answers with Foundation's day
        let calendar = MIOLocale.currentLocale().objectForKey(NSLocaleCalendar) as NSCalendar;
        if (calendar != null) calendar.firstWeekday = function(){ return Foundation._firstWeekday; };
    }

    // The first day of the week in the locale, as Date.getDay() counts (0 Sunday, 1 Monday)
    private static _firstWeekday = 1;
    static get firstWeekday(): number { return Foundation._firstWeekday; }

    // The first day (00:00) of the week of `date`
    static weekStart(date:Date): Date {
        let days = (date.getDay() - Foundation._firstWeekday + 7) % 7;
        return new Date(date.getFullYear(), date.getMonth(), date.getDate() - days);
    }
}
