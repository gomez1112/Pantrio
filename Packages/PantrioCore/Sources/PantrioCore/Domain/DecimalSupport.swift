import Foundation

public enum DecimalSupport {
  public static let zero = Decimal.zero

  public static func rounded(
    _ value: Decimal,
    scale: Int = 2,
    mode: Decimal.RoundingMode = .bankers
  ) -> Decimal {
    var source = value
    var result = Decimal()
    NSDecimalRound(&result, &source, scale, mode)
    return result
  }

  public static func divided(_ numerator: Decimal, by denominator: Decimal) -> Decimal? {
    guard denominator != .zero else { return nil }
    var lhs = numerator
    var rhs = denominator
    var result = Decimal()
    let error = NSDecimalDivide(&result, &lhs, &rhs, .bankers)
    guard error == .noError || error == .lossOfPrecision else { return nil }
    return result
  }

  public static func multiplied(_ lhs: Decimal, by rhs: Decimal) -> Decimal {
    var left = lhs
    var right = rhs
    var result = Decimal()
    _ = NSDecimalMultiply(&result, &left, &right, .bankers)
    return result
  }

  public static func clamped(_ value: Decimal, minimum: Decimal, maximum: Decimal) -> Decimal {
    min(max(value, minimum), maximum)
  }

  public static func decimal(from text: String, locale: Locale = .current) -> Decimal? {
    let normalized =
      text
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .replacingOccurrences(of: locale.groupingSeparator ?? ",", with: "")
      .replacingOccurrences(of: locale.currencySymbol ?? "$", with: "")
    return Decimal(string: normalized, locale: locale)
      ?? Decimal(
        string: normalized.replacingOccurrences(of: ",", with: "."),
        locale: Locale(identifier: "en_US_POSIX"))
  }
}

extension Decimal {
  public var isPositive: Bool { self > .zero }
  public var isNegative: Bool { self < .zero }
  public var magnitudeValue: Decimal { self < .zero ? -self : self }
}
