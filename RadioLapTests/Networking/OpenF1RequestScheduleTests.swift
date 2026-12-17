//
//  OpenF1RequestScheduleTests.swift
//  RadioLapTests
//

import Testing

struct OpenF1RequestScheduleTests {
    @Test("세 요청까지는 바로 보낸다")
    func sendsFirstThreeImmediately() {
        // Arrange
        var schedule = OpenF1RequestSchedule()
        let now = ContinuousClock.now

        // Act
        let turns = (0..<3).map { _ in schedule.reserve(at: now) }

        // Assert
        #expect(turns == [now, now, now])
    }

    @Test("네 번째부터는 세 개 앞의 요청에서 1.1초 뒤에 보낸다")
    func delaysRequestsOverLimit() {
        // Arrange
        var schedule = OpenF1RequestSchedule()
        let now = ContinuousClock.now
        let second = now + .milliseconds(1100)
        let third = now + .milliseconds(2200)

        // Act
        let turns = (0..<7).map { _ in schedule.reserve(at: now) }

        // Assert
        #expect(turns == [now, now, now, second, second, second, third])
    }

    @Test("간격이 이미 지났으면 기다리지 않는다")
    func sendsImmediatelyAfterWindow() {
        // Arrange
        var schedule = OpenF1RequestSchedule()
        let now = ContinuousClock.now
        let later = now + .milliseconds(1100)
        for _ in 0..<3 { _ = schedule.reserve(at: now) }

        // Act
        let turn = schedule.reserve(at: later)

        // Assert
        #expect(turn == later)
    }
}
