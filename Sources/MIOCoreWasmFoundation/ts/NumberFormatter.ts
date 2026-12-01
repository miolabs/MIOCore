/// <reference path="Foundation.ts" />

// Swift Foundation's NumberFormatter (Foundation.wasm). The object lives in the
// WebAssembly module; this class holds its handle and has Foundation's properties and, as
// methods, its Objective-C names (stringFromNumber, numberFromString).
//
//   let f = new NumberFormatter();
//   f.init();                                        // the app's locale
//   f.numberStyle = NumberFormatter.Style.currency;
//   f.stringFromNumber(1234.5);                      // "1234,50 €"
//   f.numberFromString("1234,50 €");                 // 1234.5
//
// Text is what Foundation gives for the locale and style, nothing is formatted here.

class NumberFormatter extends MIOFormatter
{
    private handle:number = null;
    // The formatter's properties as Foundation resolved them; read again after any change
    private resolved:any = null;

    init() {
        super.init();
        this.handle = Foundation.wasm.numberFormatterCreate(null);
    }

    initWithLocaleIdentifier(identifier:string) {
        super.init();
        this.handle = Foundation.wasm.numberFormatterCreate(identifier);
    }

    // Frees the Foundation object. Only for formatters made for one use: the app's shared
    // ones (AppDelegate) live as long as the page.
    release() {
        if (this.handle != null) Foundation.wasm.numberFormatterRelease(this.handle);
        this.handle = null;
    }

    private setProperty(key:string, value:any) {
        let properties = {};
        properties[key] = value;
        Foundation.wasm.numberFormatterSet(this.handle, properties);
        this.resolved = null;
    }

    private property(key:string): any {
        if (this.resolved == null) this.resolved = Foundation.wasm.numberFormatterProperties(this.handle);
        let value = this.resolved[key];
        return value === undefined ? null : value;
    }

    // The locale identifier ("es_ES")
    get locale(): string { return this.property("locale"); }
    set locale(value:string) { this.setProperty("locale", value); }

    get numberStyle(): NumberFormatter.Style { return this.property("numberStyle"); }
    set numberStyle(value:NumberFormatter.Style) { this.setProperty("numberStyle", value); }

    get roundingMode(): NumberFormatter.RoundingMode { return this.property("roundingMode"); }
    set roundingMode(value:NumberFormatter.RoundingMode) { this.setProperty("roundingMode", value); }

    get minimumFractionDigits(): number { return this.property("minimumFractionDigits"); }
    set minimumFractionDigits(value:number) { this.setProperty("minimumFractionDigits", value); }

    get maximumFractionDigits(): number { return this.property("maximumFractionDigits"); }
    set maximumFractionDigits(value:number) { this.setProperty("maximumFractionDigits", value); }

    get minimumIntegerDigits(): number { return this.property("minimumIntegerDigits"); }
    set minimumIntegerDigits(value:number) { this.setProperty("minimumIntegerDigits", value); }

    get usesGroupingSeparator(): boolean { return this.property("usesGroupingSeparator"); }
    set usesGroupingSeparator(value:boolean) { this.setProperty("usesGroupingSeparator", value); }

    get groupingSeparator(): string { return this.property("groupingSeparator"); }
    set groupingSeparator(value:string) { this.setProperty("groupingSeparator", value); }

    get decimalSeparator(): string { return this.property("decimalSeparator"); }
    set decimalSeparator(value:string) { this.setProperty("decimalSeparator", value); }

    get currencyCode(): string { return this.property("currencyCode"); }
    set currencyCode(value:string) { this.setProperty("currencyCode", value); }

    get currencySymbol(): string { return this.property("currencySymbol"); }
    set currencySymbol(value:string) { this.setProperty("currencySymbol", value); }

    get percentSymbol(): string { return this.property("percentSymbol"); }
    set percentSymbol(value:string) { this.setProperty("percentSymbol", value); }

    get minusSign(): string { return this.property("minusSign"); }
    set minusSign(value:string) { this.setProperty("minusSign", value); }

    get positiveFormat(): string { return this.property("positiveFormat"); }
    set positiveFormat(value:string) { this.setProperty("positiveFormat", value); }

    get negativeFormat(): string { return this.property("negativeFormat"); }
    set negativeFormat(value:string) { this.setProperty("negativeFormat", value); }

    // What a number is multiplied by to print it (percent: 100)
    get multiplier(): number { return this.property("multiplier"); }
    set multiplier(value:number) { this.setProperty("multiplier", value); }

    get isLenient(): boolean { return this.property("isLenient"); }
    set isLenient(value:boolean) { this.setProperty("isLenient", value); }

    // No number (null, undefined) prints as zero, as the screens expect
    stringFromNumber(number:number): string {
        let value = typeof number == "number" && isNaN(number) == false ? number : Number(number);
        if (isNaN(value)) value = 0;
        return Foundation.wasm.numberFormatterString(this.handle, value);
    }

    // null when the text isn't a number for this formatter
    numberFromString(str:string): number {
        if (str == null) return null;
        let value = Foundation.wasm.numberFormatterNumber(this.handle, str);
        return isNaN(value) ? null : value;
    }

    stringForObjectValue(value:any): string {
        return this.stringFromNumber(value);
    }

    getObjectValueForString(str:string): any {
        return this.numberFromString(str);
    }

    // While typing (MUITextField): keeps what can still become a number, with the
    // formatter's own symbols. Foundation checks nothing until the text is whole, so this
    // only filters characters; numberFromString reads the result.
    isPartialStringValid(str:string): [boolean, string] {
        if (str.length == 0) return [true, str];

        let decimalSeparator = this.decimalSeparator ?? ",";
        let groupingSeparator = this.groupingSeparator ?? "";
        let minusSign = this.minusSign ?? "-";
        let percentSymbol = this.numberStyle == NumberFormatter.Style.percent ? (this.percentSymbol ?? "%") : null;

        let text = "";
        let digits = 0;
        let decimal = false;
        let percent = false;
        for (let index = 0; index < str.length; index++) {
            let ch = str[index];
            if (ch >= "0" && ch <= "9") {
                text += ch;
                digits++;
            }
            else if (ch == decimalSeparator && decimal == false) {
                text += ch;
                decimal = true;
            }
            else if (ch == groupingSeparator && decimal == false && digits > 0) {
                text += ch;
            }
            else if ((ch == minusSign || ch == "-") && text.length == 0) {
                text += ch;
            }
            else if (ch == percentSymbol && percent == false) {
                text += ch;
                percent = true;
            }
            else if (ch == " " || ch == " " || ch == " ") {
                continue;
            }
            else {
                return [text.length > 0, text];
            }
        }

        return [true, text];
    }
}

namespace NumberFormatter
{
    // NumberFormatter.Style, with Foundation's raw values
    export enum Style {
        none = 0,
        decimal = 1,
        currency = 2,
        percent = 3,
        scientific = 4,
        spellOut = 5,
        ordinal = 6,
        currencyISOCode = 8,
        currencyPlural = 9,
        currencyAccounting = 10
    }

    // NumberFormatter.RoundingMode, with Foundation's raw values
    export enum RoundingMode {
        ceiling = 0,
        floor = 1,
        down = 2,
        up = 3,
        halfEven = 4,
        halfDown = 5,
        halfUp = 6
    }
}
