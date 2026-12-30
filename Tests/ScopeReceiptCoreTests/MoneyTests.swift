import Foundation
import Testing
@testable import ScopeReceiptCore

struct MoneyTests {
    @Test(arguments: ["0", "0.01", "220", "220.0", "220.00", "100000.00", "1,000", "1,000.00", "12,345", "1,50", "0,25", "100000,00", "100,000.00", "100,000", "1,234.5", "1234,50"])
    func acceptsExactUSD(_ text: String) throws {
        let value = try Money.parse(text)
        #expect(try Money.parse(value.inputString) == value)
    }

    @Test func groupedFormsHaveExactCents() throws {
        #expect(try Money.parse("1,000").cents == 100_000)
        #expect(try Money.parse("1,000.00").cents == 100_000)
        #expect(try Money.parse("12,345").cents == 1_234_500)
        #expect(try Money.parse("1,50").cents == 150)
        #expect(try Money.parse("0,25").cents == 25)
        #expect(try Money.parse("100000,00").cents == 10_000_000)
        #expect(try Money.parse("100,000.00").cents == 10_000_000)
        #expect(try Money.parse("100,000").cents == 10_000_000)
        #expect(try Money.parse("1,234.5").cents == 123_450)
        #expect(try Money.parse("1234,50").cents == 123_450)
        #expect(try Money.parse("1,234.5").inputString == "1234.50")
        #expect(try Money.parse("1,50").inputString == "1.50")
        #expect(try Money.parse("100000,00").inputString == "100000.00")
    }

    @Test(arguments: ["", "-1", "+1", "1.001", "1.", ".5", "1,00.5", "1,0000", "12,34,567", "1,", ",5", "$2", "USD 2", "EUR 2", "1e2", "NaN", "١٢", "100000.01", "123,456", "1,234.50.1", "9223372036854775807", String(repeating: "9", count: 100), "100,000.01", "100000,01", "1,2345.00", "1234,56.00", "1,234,56.00", "1,234.567"])
    func rejectsInvalidOrOverflow(_ text: String) {
        #expect(throws: (any Error).self) { try Money.parse(text) }
    }

    @Test func exactCheckedSum() throws {
        #expect(try Money.parse("220").adding(Money.parse("45")).cents == 26_500)
        #expect(try Money.parse("0.10").adding(Money.parse("0.20")).formatted == "USD 0.30")
        #expect(throws: (any Error).self) { try Money.parse("100000").adding(Money(cents: 1)) }
        #expect(throws: (any Error).self) { try Money(cents: -1) }
        #expect(throws: (any Error).self) { try Money(cents: Int64.max) }
    }

    @Test func exactValidationMessages() throws {
        let help = "Use USD digits with up to two decimal places, for example 220.00. Thousands grouping like 1,000 is accepted; no currency symbols or other separators."
        let range = "Enter a nonnegative USD amount no greater than 100,000.00."
        let tooLarge = "That USD amount is too large."
        let revisedTooLarge = "The revised quoted total is too large."

        #expect(throws: ScopeError.invalid(help)) { try Money.parse("1,00.5") }
        #expect(throws: ScopeError.invalid(help)) { try Money.parse("1, 000") }
        #expect(throws: ScopeError.invalid(tooLarge)) { try Money.parse("9223372036854775807") }
        #expect(throws: ScopeError.invalid(tooLarge)) { try Money.parse("92233720368547758.08") }
        #expect(throws: ScopeError.invalid(range)) { try Money.parse("100000.01") }
        #expect(throws: ScopeError.invalid(range)) { try Money(cents: -1) }
        #expect(throws: ScopeError.invalid(range)) { try Money(cents: 10_000_001) }
        #expect(throws: ScopeError.invalid(revisedTooLarge)) { try Money.parse("100000").adding(Money(cents: 1)) }
        #expect(throws: ScopeError.invalid(revisedTooLarge)) { try Money.parse("100000").adding(Money.parse("100000")) }
        #expect(try Money.parse("60000").adding(Money.parse("40000")).cents == 10_000_000)
        #expect(try Money.parse("0").adding(Money.parse("0")).cents == 0)
    }

    @Test func decodingCannotBypassMoneyValidation() throws {
        for text in ["{\"cents\":-1}", "{\"cents\":10000001}"] {
            #expect(throws: (any Error).self) { try JSONDecoder().decode(Money.self, from: Data(text.utf8)) }
        }
    }
}
