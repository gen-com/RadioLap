//
//  SessionKind+Title.swift
//  RadioLap
//

extension SessionKind {
    /// 화면에 표시하는 세션 종류의 이름.
    var title: String {
        switch self {
        case .practice1: "연습 1"
        case .practice2: "연습 2"
        case .practice3: "연습 3"
        case .sprintQualifying: "스프린트 예선"
        case .sprint: "스프린트"
        case .qualifying: "예선"
        case .race: "레이스"
        }
    }
}
