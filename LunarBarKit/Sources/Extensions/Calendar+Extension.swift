//
//  Calendar+Extension.swift
//
//  Created by cyan on 12/21/23.
//

import Foundation

public extension Calendar {
  /// Overrides the first weekday of `solar`, 1 = Sunday, 2 = Monday, nil = follow the system.
  ///
  /// Guards the stored value with a lock because calendars are read from multiple threads.
  static var firstWeekdayOverride: Int? {
    get { firstWeekdayLock.withLock { storedFirstWeekdayOverride } }
    set { firstWeekdayLock.withLock { storedFirstWeekdayOverride = newValue } }
  }

  /// Returns a gregorian calendar, use Calendar.autoupdatingCurrent when possible.
  ///
  /// We must use a gregorian calendar to represent the solar system,
  /// if the current calendar is gregorian, we should use it instead of creating a gregorian calendar,
  /// the reason is that the first weekday of a calendar can be customized.
  static var solar: Calendar {
    let current = autoupdatingCurrent
    var calendar: Calendar
    if current.identifier == .gregorian {
      calendar = current
    } else {
      var gregorian = Calendar(identifier: .gregorian)
      gregorian.firstWeekday = current.firstWeekday
      calendar = gregorian
    }

    if let firstWeekdayOverride {
      calendar.firstWeekday = firstWeekdayOverride
    }

    return calendar
  }

  /// Week number based on the system locale's week rules.
  ///
  /// This intentionally doesn't use `firstWeekdayOverride`, changing the first weekday
  /// of the calendar shouldn't change which week a date belongs to.
  static func weekNumber(of date: Date) -> Int? {
    let current = autoupdatingCurrent
    if current.identifier == .gregorian {
      return current.component(.weekOfYear, from: date)
    }

    var gregorian = Calendar(identifier: .gregorian)
    gregorian.locale = current.locale
    gregorian.timeZone = current.timeZone
    gregorian.firstWeekday = current.firstWeekday
    gregorian.minimumDaysInFirstWeek = current.minimumDaysInFirstWeek
    return gregorian.component(.weekOfYear, from: date)
  }

  /// Returns a lunar calendar, basically the Chinese calendar.
  static let lunar = Self(identifier: .chinese)

  /**
   In most calendars, this should be just 7, but this is not always true.
   */
  var numberOfDaysInWeek: Int {
    weekdaySymbols.count
  }

  /**
   Always fill the calendar with 42 dates, even for months with fewer days like February.
   */
  var numberOfRowsInMonth: Int {
    6
  }

  /**
   Basically `veryShortStandaloneWeekdaySymbols`, takes `firstWeekday` into account.
   */
  var orderedVeryShortWeekdaySymbols: [String] {
    orderedWeekdaySymbols(veryShortStandaloneWeekdaySymbols)
  }

  /**
   Basically `standaloneWeekdaySymbols`, takes `firstWeekday` into account.
   */
  var orderedWeekdaySymbols: [String] {
    orderedWeekdaySymbols(standaloneWeekdaySymbols)
  }

  /**
   Indices of weekends, taking **firstWeekday** into account.

   Possible results:

   ```swift
   [6, 0], // S M T W T F S
   [5, 6], // M T W T F S S
   [4, 5], // T W T F S S M
   [3, 4], // W T F S S M T
   [2, 3], // T F S S M T W
   [1, 2], // F S S M T W T
   [0, 1], // S S M T W T F
   ```
   */
  var weekendIndices: [Int] {
    [
      (numberOfDaysInWeek - firstWeekday),
      (numberOfDaysInWeek - firstWeekday + 1) % numberOfDaysInWeek,
    ]
  }

  /**
   Returns all dates by filling the calendar, leading and trailing dates are included.

   Note, this function takes **first weekday** into account.
   */
  func allDatesFillingMonth(from date: Date) -> [Date]? {
    guard let startDate = startDateFillingMonth(from: date) else {
      return nil
    }

    // Depending on the first weekday, the number of days in a month may vary,
    // but we always need 42 items to create the calendar.
    let numberOfDays = numberOfDaysInWeek * numberOfRowsInMonth
    let allDates = (0..<numberOfDays).compactMap {
      self.date(byAdding: .day, value: $0, to: startDate)
    }

    Logger.assert(allDates.count == numberOfDays, "It should always return 42 dates")
    return allDates
  }

  func startOfMonth(from date: Date) -> Date? {
    self.date(from: dateComponents([.year, .month], from: date))
  }

  func endOfMonth(from date: Date) -> Date? {
    guard let startOfMonth = startOfMonth(from: date) else {
      return nil
    }

    return self.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)
  }

  func endOfDay(for date: Date) -> Date {
    var components = DateComponents()
    components.day = 1
    components.second = -1

    return self.date(byAdding: components, to: startOfDay(for: date)) ?? date
  }

  func daysBetween(from startDate: Date, to endDate: Date) -> Int? {
    dateComponents([.day], from: startOfDay(for: startDate), to: startOfDay(for: endDate)).day
  }

  func isLastDayOfYear(from date: Date) -> Bool {
    guard let lastDay = lastDayOfYear(from: date) else {
      return false
    }

    return isDate(date, inSameDayAs: lastDay)
  }

  func isDate(_ date1: Date, inSameMonthAs date2: Date) -> Bool {
    let components1 = dateComponents([.year, .month], from: date1)
    let components2 = dateComponents([.year, .month], from: date2)
    return components1.year == components2.year && components1.month == components2.month
  }

  func isLeapMonth(from date: Date) -> Bool {
    dateComponents([.isLeapMonth], from: date).isLeapMonth ?? false
  }

  func year(from date: Date) -> Int {
    component(.year, from: date)
  }

  func month(from date: Date) -> Int {
    component(.month, from: date)
  }
}

// MARK: - Private

private extension Calendar {
  static let firstWeekdayLock = NSLock()
  nonisolated(unsafe) static var storedFirstWeekdayOverride: Int?

  /**
   Properties like weekdaySymbols don't reflect changes to firstWeekday, this method reorders them.
   */
  func orderedWeekdaySymbols(_ symbols: [String]) -> [String] {
    Array(symbols[(firstWeekday - 1)..<symbols.count] + symbols[0..<(firstWeekday - 1)])
  }

  /**
   The start date of the current month by filling the calendar, leading dates in previous month are included.

   Note, this function takes **first weekday** into account.
   */
  func startDateFillingMonth(from date: Date) -> Date? {
    guard let startOfMonth = startOfMonth(from: date) else {
      Logger.assertFail("Failed to get the start of month for: \(date)")
      return nil
    }

    let weekday = component(.weekday, from: startOfMonth)
    let extraDays = (numberOfDaysInWeek - firstWeekday + weekday) % numberOfDaysInWeek
    return self.date(byAdding: .day, value: -extraDays, to: startOfMonth)
  }

  func lastDayOfYear(from date: Date) -> Date? {
    guard let newYear = self.date(from: DateComponents(year: year(from: date) + 1, month: 1, day: 1)) else {
      return nil
    }

    return self.date(byAdding: .day, value: -1, to: newYear)
  }
}
