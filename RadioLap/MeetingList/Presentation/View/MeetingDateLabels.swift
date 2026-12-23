//
//  MeetingDateLabels.swift
//  RadioLap
//

import Foundation

/// 대회와 세션의 절대 시각을 전달받은 시간대와 언어로 표현한다.
struct MeetingDateLabels {
    let timeZone: TimeZone
    let locale: Locale

    /// 대회의 시작일부터 종료일까지. 종료가 시작보다 이르면 시작일만 표시한다.
    func period(of meeting: Meeting) -> String {
        let range = meeting.startsAt..<max(meeting.startsAt, meeting.endsAt)
        let style = Date.IntervalFormatStyle(locale: locale, timeZone: timeZone)
        return range.formatted(style.month().day())
    }

    /// 세션이 시작하는 날짜와 시각.
    func start(of session: Session) -> String {
        let style = Date.FormatStyle(locale: locale, timeZone: timeZone)
        return session.startsAt.formatted(style.month().day().weekday().hour().minute())
    }
}
