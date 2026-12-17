//
//  OpenF1RequestPacer.swift
//  RadioLap
//

/// OpenF1의 초당 요청 제한을 넘지 않도록 요청을 보낼 시각을 정한다.
nonisolated struct OpenF1RequestSchedule {
    private static let maximumCount = 3
    private static let window: Duration = .milliseconds(1100)

    /// 최근에 배정한 시각. 오래된 순서이며 최대 `maximumCount`개이다.
    private var recent: [ContinuousClock.Instant] = []

    /// 다음 요청을 보낼 수 있는 가장 이른 시각을 배정한다.
    mutating func reserve(at now: ContinuousClock.Instant) -> ContinuousClock.Instant {
        let turn = recent.count < Self.maximumCount ? now : max(now, recent[0] + Self.window)
        recent = Array((recent + [turn]).suffix(Self.maximumCount))
        return turn
    }
}

/// 여러 화면이 함께 쓰는 요청의 차례를 지킨다.
actor OpenF1RequestPacer {
    private var schedule = OpenF1RequestSchedule()

    /// 차례가 될 때까지 기다린다. 기다리는 중에 취소되면 `CancellationError`를 던진다.
    func waitForTurn() async throws {
        try await Task.sleep(until: schedule.reserve(at: .now), clock: .continuous)
    }
}
