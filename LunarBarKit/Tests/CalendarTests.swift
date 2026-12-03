//
//  CalendarTests.swift
//
//  Created by cyan on 12/29/23.
//

import LunarBarKit
import XCTest

final class CalendarTests: XCTestCase {
  func testCalendarIdentifier() {
    XCTAssertEqual(Calendar.solar.identifier, .gregorian)
    XCTAssertEqual(Calendar.lunar.identifier, .chinese)
  }

  func testNumberOfDaysInWeek() {
    XCTAssertEqual(Calendar.solar.numberOfDaysInWeek, 7)
    XCTAssertEqual(Calendar.lunar.numberOfDaysInWeek, 7)
  }

  func testWeekdaySymbols() {
    XCTAssertEqual({
      var calendar = Calendar.solar
      calendar.locale = Locale(identifier: "en-US")
      calendar.firstWeekday = 7 // Saturday

      return calendar
    }().orderedVeryShortWeekdaySymbols, ["S", "S", "M", "T", "W", "T", "F"])

    XCTAssertEqual({
      var calendar = Calendar.solar
      calendar.locale = Locale(identifier: "zh-Hans")
      calendar.firstWeekday = 2 // Monday

      return calendar
    }().orderedVeryShortWeekdaySymbols, ["一", "二", "三", "四", "五", "六", "日"])
  }

  func testWeekendIndices() {
    let possibleResults = [
      [6, 0], // S M T W T F S
      [5, 6], // M T W T F S S
      [4, 5], // T W T F S S M
      [3, 4], // W T F S S M T
      [2, 3], // T F S S M T W
      [1, 2], // F S S M T W T
      [0, 1], // S S M T W T F
    ]

    for firstWeekday in 1...7 {
      var calendar = Calendar.solar
      calendar.firstWeekday = firstWeekday
      XCTAssertEqual(calendar.weekendIndices, possibleResults[firstWeekday - 1])
    }
  }

  func testAllDatesFillingMonth() {
    for firstWeekday in 1...7 {
      var calendar = Calendar.solar
      calendar.firstWeekday = firstWeekday

      var components = DateComponents()
      components.year = 2024
      components.month = 2
      components.day = 10

      let monthDate = calendar.date(from: components) ?? .now
      let firstDate = calendar.allDatesFillingMonth(from: monthDate)?.first ?? .now
      XCTAssertEqual(calendar.dateComponents([.weekday], from: firstDate).weekday, firstWeekday)
    }
  }

  func testStartOfMonth() {
    var components = DateComponents()
    components.year = 2024
    components.month = 2
    components.day = 15

    guard let date = Calendar.solar.date(from: components),
          let startOfMonth = Calendar.solar.startOfMonth(from: date) else {
      fatalError("Missing dates")
    }

    XCTAssertEqual(Calendar.solar.component(.day, from: startOfMonth), 1)
  }

  func testEndOfMonth() {
    var components = DateComponents()
    components.year = 2024
    components.month = 2
    components.day = 1

    guard let date = Calendar.solar.date(from: components),
          let endOfMonth = Calendar.solar.endOfMonth(from: date) else {
      fatalError("Missing dates")
    }

    XCTAssertEqual(Calendar.solar.component(.day, from: endOfMonth), 29)
  }

  func testFirstWeekdayOverride() {
    defer { Calendar.firstWeekdayOverride = nil }

    Calendar.firstWeekdayOverride = 1
    var sundayFirst = Calendar.solar
    sundayFirst.locale = Locale(identifier: "en-US")
    XCTAssertEqual(sundayFirst.firstWeekday, 1)
    XCTAssertEqual(sundayFirst.orderedVeryShortWeekdaySymbols, ["S", "M", "T", "W", "T", "F", "S"])

    Calendar.firstWeekdayOverride = 2
    var mondayFirst = Calendar.solar
    mondayFirst.locale = Locale(identifier: "zh-Hans")
    XCTAssertEqual(mondayFirst.firstWeekday, 2)
    XCTAssertEqual(mondayFirst.orderedVeryShortWeekdaySymbols, ["一", "二", "三", "四", "五", "六", "日"])
  }

  func testWeekNumberIgnoresFirstWeekday() {
    guard let date = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2025, month: 1, day: 5)) else {
      return XCTFail("Failed to create date from components")
    }

    defer { Calendar.firstWeekdayOverride = nil }

    Calendar.firstWeekdayOverride = 1
    let sundayFirstWeek = Calendar.weekNumber(of: date)

    Calendar.firstWeekdayOverride = 2
    let mondayFirstWeek = Calendar.weekNumber(of: date)

    XCTAssertNotNil(sundayFirstWeek)
    XCTAssertEqual(sundayFirstWeek, mondayFirstWeek)
    XCTAssertTrue((1...53).contains(sundayFirstWeek ?? 0))
  }

  func testIsLastDayOfYear() {
    var components = DateComponents()
    components.year = 2024
    components.month = 12
    components.day = 31

    guard let date = Calendar.solar.date(from: components) else {
      XCTFail("Failed to create date from components")
      return
    }

    XCTAssertTrue(Calendar.solar.isLastDayOfYear(from: date))
  }
}
