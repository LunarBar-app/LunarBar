//
//  WeekdayView.swift
//  LunarBarMac
//
//  Created by cyan on 12/21/23.
//

import AppKit
import AppKitControls
import LunarBarKit

/**
 Weekday symbols, showing the shortest representation of each weekday.

 Example: [ S M T W T F S ]
 */
final class WeekdayView: NSStackView {
  private var symbolLabels = [TextLabel]()

  init() {
    super.init(frame: .zero)
    distribution = .fillEqually
    spacing = 0

    setAccessibilityElement(true)
    setAccessibilityRole(.group)
    setAccessibilityLabel(Localized.UI.accessibilityWeekdayArea)

    for _ in 0..<Calendar.solar.numberOfDaysInWeek {
      let label = TextLabel()
      label.alignment = .center
      label.textColor = Colors.primaryLabel
      label.font = .mediumSystemFont(ofSize: Constants.fontSize)
      addArrangedSubview(label)
      symbolLabels.append(label)
    }

    updateSymbols()
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  /// Reloads the symbols, ordered by the current first weekday.
  func updateSymbols() {
    let shortSymbols = Calendar.solar.orderedVeryShortWeekdaySymbols
    let fullSymbols = Calendar.solar.orderedWeekdaySymbols
    Logger.assert(shortSymbols.count == fullSymbols.count, "Invalid weekday symbols")
    Logger.assert(Calendar.solar.weekendIndices.count == 2, "Invalid weekend indices")

    guard shortSymbols.count == symbolLabels.count else {
      return Logger.assertFail("Mismatched weekday symbols")
    }

    for (index, label) in symbolLabels.enumerated() {
      label.stringValue = shortSymbols[index]
      label.setAccessibilityLabel(fullSymbols[index])
    }

    updateAppearance()
  }

  func updateAppearance(increaseContrast: Bool = AppDesign.increaseContrast) {
    let weekendIndices = Calendar.solar.weekendIndices
    for (index, label) in arrangedSubviews.enumerated() {
      label.alphaValue = !increaseContrast && weekendIndices.contains(index)
        ? AlphaLevels.secondary : AlphaLevels.primary
    }
  }
}

// MARK: - Private

private extension WeekdayView {
  enum Constants {
    static let fontSize: Double = FontSizes.regular
  }
}
