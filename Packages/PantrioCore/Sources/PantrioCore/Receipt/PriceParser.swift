import Foundation

public struct ParsedAmount: Equatable, Sendable {
  public let amount: Decimal
  public let range: Range<String.Index>
  public let rawToken: String

  public init(amount: Decimal, range: Range<String.Index>, rawToken: String) {
    self.amount = amount
    self.range = range
    self.rawToken = rawToken
  }
}

public enum PriceParser {
  private static let amountPattern =
    #"(?<![A-Za-z0-9])[-−]?\s*[$€£]?\s*[0-9OoIl|]{1,7}(?:[.,][0-9OoIl|]{2})(?![A-Za-z0-9])"#

  public static func amounts(in text: String) -> [ParsedAmount] {
    guard let expression = try? NSRegularExpression(pattern: amountPattern) else { return [] }
    let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
    return expression.matches(in: text, range: nsRange).compactMap { match in
      guard let range = Range(match.range, in: text) else { return nil }
      let token = String(text[range])
      guard let amount = parseToken(token) else { return nil }
      return ParsedAmount(amount: amount, range: range, rawToken: token)
    }
  }

  public static func trailingAmount(in text: String) -> ParsedAmount? {
    let values = amounts(in: text)
    guard let last = values.last else { return nil }
    let trailing = text[last.range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
    return trailing.isEmpty ? last : nil
  }

  public static func parseToken(_ token: String) -> Decimal? {
    var value =
      token
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .replacingOccurrences(of: "−", with: "-")
      .replacingOccurrences(of: "$", with: "")
      .replacingOccurrences(of: "€", with: "")
      .replacingOccurrences(of: "£", with: "")
      .replacingOccurrences(of: " ", with: "")

    value = repairOCRDigits(in: value)
    if value.contains(","), !value.contains(".") {
      value = value.replacingOccurrences(of: ",", with: ".")
    } else {
      value = value.replacingOccurrences(of: ",", with: "")
    }
    return Decimal(string: value, locale: Locale(identifier: "en_US_POSIX"))
  }

  public static func repairOCRDigits(in token: String) -> String {
    token.map { character in
      switch character {
      case "O", "o": "0"
      case "I", "l", "|": "1"
      default: character
      }
    }.reduce(into: "") { $0.append($1) }
  }
}
