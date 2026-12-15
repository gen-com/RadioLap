# 레이스 목록 화면 상태
[기능 목적](../README.md), [현재 작업 범위](../AGENTS.md#현재-작업-범위)와 [UseCase 계약](UseCaseContract.md)을 바탕으로 ViewModel의 공개 계약과 View의 책임을 정의합니다. 구현과 테스트의 검증 기준은 [완료기준](CompletionCriteria.md)을 따릅니다.

## ViewModel의 책임과 공개 계약
ViewModel은 목록 조회·상태 전환·취소와 요청 결과의 유효성을 관리합니다. View가 사용하는 상태와 동작은 `RaceListPresentation`으로 정의하며 구체 구현과 분리합니다.

```swift
@MainActor
protocol RaceListPresentation: AnyObject, Observable {
    var season: Int { get }
    var state: RaceListState { get }
    func load()
    func cancel()
}
```

## 상태
```swift
enum RaceListState: Equatable {
    case idle
    case loading
    case content([Race])
    case empty
    case failed(message: String)
}
```

| 상태 | 의미 |
| --- | --- |
| `idle` | 최초 조회 전 또는 조회 취소 후 |
| `loading` | 유효한 조회 진행 중 |
| `content` | 정렬된 레이스가 한 건 이상 있음 |
| `empty` | 정상 조회했으나 조건에 맞는 레이스가 없음 |
| `failed` | 조회 실패와 사용자 안내 메시지 |

목록은 content 안에서만 보관하며 목록·로딩·오류를 별도 상태로 중복 관리하지 않습니다. 빈 배열은 content([])가 아닌 empty로 표현합니다.

## 조회와 취소
`load()`는 최초 조회와 재시도에 함께 쓰는 조회 시작 동작이고, `cancel()`은 진행 중인 조회를 취소합니다. 상태 전환, 결과 반영, 연속 요청과 늦은 응답의 처리는 [완료기준의 ViewModel 항목](CompletionCriteria.md#3-viewmodel)을 따릅니다.

취소는 UseCase와 하위 Repository 작업의 즉시 종료를 보장하지 않습니다. 그래서 ViewModel은 요청의 종료를 기다리지 않고 상태를 전환하며, 취소되거나 대체된 요청의 결과는 반영하지 않습니다.

## View의 책임
View는 상태를 표시하고 조회 시점과 화면 이동을 정합니다. 조회·취소 시점, 상태별 표시, 날짜 표시와 이동의 기준은 [완료기준의 화면 항목](CompletionCriteria.md#4-화면)을 따릅니다.

- 시즌은 ViewModel의 `season`을 사용하고 View가 따로 보관하지 않습니다.
- 날짜와 시간은 `Race.startsAt`에 기기 시간대를 적용해 표시만 합니다. 개최지 시차를 적용하거나 `startsAt`과 정렬을 바꾸지 않습니다.
- 레이스 선택과 화면 이동 상태는 View가 소유하며 목록 조회 상태에 포함하지 않습니다.
