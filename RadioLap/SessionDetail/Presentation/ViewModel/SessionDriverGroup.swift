//
//  SessionDriverGroup.swift
//  RadioLap
//

/// 결과와 순위의 유무로 나눈 표시 그룹.
struct SessionDriverGroup: Equatable {
    /// 그룹의 안내를 결정하는 구분.
    let kind: Kind

    /// UseCase가 제공한 순서를 유지하는 비어 있지 않은 드라이버 목록.
    let drivers: [SessionDriver]

    /// 선언한 순서가 그룹의 표시 순서다.
    enum Kind: CaseIterable {
        /// 결과와 순위가 있음.
        case ranked
        /// 결과는 있으나 순위가 없음.
        case unranked
        /// 결과가 없음.
        case resultsUnavailable
    }
}
