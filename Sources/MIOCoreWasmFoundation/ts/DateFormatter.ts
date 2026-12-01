/// <reference path="Foundation.ts" />

// Swift Foundation's DateFormatter (Foundation.wasm). The object lives in the WebAssembly
// module; this class holds its handle and has Foundation's properties and, as methods, its
// Objective-C names (stringFromDate, dateFromString).
//
//   let f = new DateFormatter();
//   f.init();                                    // the app's locale, the browser's time zone
//   f.dateStyle = DateFormatter.Style.short;
//   f.timeStyle = DateFormatter.Style.none;
//   f.stringFromDate(new Date());                // "26/11/26"
//   f.dateFromString("26/11/26");                // that day at 00:00
//
// As in Foundation, a new formatter has no style: set dateStyle / timeStyle or dateFormat.
// Text without a date ("15:05") parses to that time on 1 January 2000.

class DateFormatter extends MIOFormatter
{
    private handle:number = null;
    // The formatter's properties as Foundation resolved them; read again after any change
    private resolved:any = null;

    init() {
        super.init();
        this.handle = Foundation.wasm.dateFormatterCreate(null, null);
    }

    // `timeZone`: an IANA identifier ("Europe/Madrid"); null is the browser's
    initWithLocaleIdentifier(identifier:string, timeZone:string = null) {
        super.init();
        this.handle = Foundation.wasm.dateFormatterCreate(identifier, timeZone);
    }

    // Frees the Foundation object. Only for formatters made for one use: the app's shared
    // ones (AppDelegate) live as long as the page.
    release() {
        if (this.handle != null) Foundation.wasm.dateFormatterRelease(this.handle);
        this.handle = null;
    }

    private setProperty(key:string, value:any) {
        let properties = {};
        properties[key] = value;
        Foundation.wasm.dateFormatterSet(this.handle, properties);
        this.resolved = null;
    }

    private property(key:string): any {
        if (this.resolved == null) this.resolved = Foundation.wasm.dateFormatterProperties(this.handle);
        let value = this.resolved[key];
        return value === undefined ? null : value;
    }

    // The locale identifier ("es_ES")
    get locale(): string { return this.property("locale"); }
    set locale(value:string) { this.setProperty("locale", value); }

    // The IANA time zone identifier ("Europe/Madrid")
    get timeZone(): string { return this.property("timeZone"); }
    set timeZone(value:string) { this.setProperty("timeZone", value); }

    get dateStyle(): DateFormatter.Style { return this.property("dateStyle"); }
    set dateStyle(value:DateFormatter.Style) { this.setProperty("dateStyle", value); }

    get timeStyle(): DateFormatter.Style { return this.property("timeStyle"); }
    set timeStyle(value:DateFormatter.Style) { this.setProperty("timeStyle", value); }

    // The pattern ("d/M/yy, H:mm"): the one the styles gave, or the one set here
    get dateFormat(): string { return this.property("dateFormat"); }
    set dateFormat(value:string) { this.setProperty("dateFormat", value); }

    // The locale's own pattern for these fields: "MMMMy" → "noviembre de 2026"
    setLocalizedDateFormatFromTemplate(template:string) { this.setProperty("template", template); }

    get isLenient(): boolean { return this.property("isLenient"); }
    set isLenient(value:boolean) { this.setProperty("isLenient", value); }

    get doesRelativeDateFormatting(): boolean { return this.property("doesRelativeDateFormatting"); }
    set doesRelativeDateFormatting(value:boolean) { this.setProperty("doesRelativeDateFormatting", value); }

    get monthSymbols(): string[] { return this.property("monthSymbols"); }
    get shortMonthSymbols(): string[] { return this.property("shortMonthSymbols"); }
    get standaloneMonthSymbols(): string[] { return this.property("standaloneMonthSymbols"); }
    get weekdaySymbols(): string[] { return this.property("weekdaySymbols"); }
    get shortWeekdaySymbols(): string[] { return this.property("shortWeekdaySymbols"); }
    get veryShortWeekdaySymbols(): string[] { return this.property("veryShortWeekdaySymbols"); }
    // 1 = Sunday
    get firstWeekday(): number { return this.property("firstWeekday"); }

    // No date gives null, as the screens expect
    stringFromDate(date:Date): string {
        if (date == null) return null;
        let time = date.getTime();
        if (isNaN(time)) return null;
        return Foundation.wasm.dateFormatterString(this.handle, time);
    }

    // null when the text isn't a date for this formatter
    dateFromString(str:string): Date {
        if (str == null || str.length == 0) return null;
        let time = Foundation.wasm.dateFormatterDate(this.handle, str);
        return isNaN(time) ? null : new Date(time);
    }

    stringForObjectValue(value:any): string {
        return this.stringFromDate(value);
    }

    getObjectValueForString(str:string): any {
        return this.dateFromString(str);
    }

    // While typing (MUITextField). A numeric format ("d/M/yy, H:mm") keeps digits and its
    // separators; one with names ("26 nov 2026", "3:05 p. m.") keeps everything. Foundation
    // checks nothing until the text is whole: dateFromString reads the result.
    isPartialStringValid(str:string): [boolean, string] {
        if (str.length == 0) return [true, str];

        let format = this.dateFormat ?? "";
        // Month or weekday names, eras, am / pm: MMM, EEE, G, a… (quoted text aside)
        let pattern = format.replace(/'[^']*'/g, "");
        if (/M{3,}|L{3,}|E|c{3,}|G|a|b|B|z|Z|O|v|V|X|x/.test(pattern)) return [true, str];

        let separators = "/-.: ," + pattern.replace(/[A-Za-z]/g, "");
        let text = "";
        for (let index = 0; index < str.length; index++) {
            let ch = str[index];
            if ((ch >= "0" && ch <= "9") || separators.indexOf(ch) >= 0) text += ch;
            else return [text.length > 0, text];
        }

        return [true, text];
    }
}

namespace DateFormatter
{
    // DateFormatter.Style, with Foundation's raw values
    export enum Style {
        none = 0,
        short = 1,
        medium = 2,
        long = 3,
        full = 4
    }
}
