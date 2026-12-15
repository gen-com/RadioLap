# 레이스 상세 화면 상태와 동작

[기능 목적](../README.md), [현재 작업 범위](../AGENTS.md#현재-작업-범위)와 [UseCase 계약](UseCaseContract.md)을 바탕으로 ViewModel의 공개 계약과 View의 책임을 정의합니다. 구현과 테스트의 검증 기준은 [완료기준](CompletionCriteria.md)을 따릅니다.

## ViewModel의 책임과 공개 계약

ViewModel은 목록에서 선택한 Race로 참가자·결과 조회를 요청하고, 요청 결과의 유효성과 화면 상태, 드라이버 그룹의 구성과 순서를 관리합니다. View가 사용하는 상태와 동작은 `RaceDetailPresentation`으로 정의하며 구체 구현과 분리합니다.

```swift
@MainActor
protocol RaceDetailPresentation: AnyObject, Observable {
    var race: Race { get }
    var state: RaceDetailState { get }
    func load()
    func cancel()
}
```

드라이버 선택과 화면 이동은 View가 담당하므로 ViewModel에 선택 메서드를 두지 않습니다.

## 상태

```swift
enum RaceDetailState: Equatable {
    case idle
    case loading
    case content([RaceDriverGroup])
    case empty
    case failed(message: String)
}

struct RaceDriverGroup: Equatable {
    let kind: Kind
    let drivers: [RaceDriver]

    enum Kind: Equatable {
        case ranked
        case unranked
        case resultsUnavailable
    }
}
```

| 상태 | 의미 |
| --- | --- |
| `idle` | 최초 조회 전 또는 조회 취소 후 |
| `loading` | 유효한 조회 진행 중 |
| `content` | 참가자가 한 명 이상 있으며 표시 순서대로 그룹을 구성함 |
| `empty` | 정상 조회했으나 참가자가 없음 |
| `failed` | 조회 실패와 사용자 안내 메시지 |

state는 드라이버 영역만 표현합니다. 레이스 기본 정보는 목록에서 받은 Race에 있으므로 조회 상태와 관계없이 표시합니다. 빈 참가자는 content([])가 아닌 empty로 표현합니다. 그룹의 구성과 순서는 [드라이버 그룹](#드라이버-그룹)을 따릅니다.

## 조회와 취소

`load()`는 최초 조회와 재시도에 함께 쓰는 조회 시작 동작이고, `cancel()`은 진행 중인 조회를 취소합니다. 상태 전환, 결과 반영, 연속 요청과 늦은 응답의 처리는 [완료기준의 ViewModel 항목](CompletionCriteria.md#3-viewmodel)을 따릅니다.

취소는 UseCase와 하위 Repository 작업의 즉시 종료를 보장하지 않습니다. 그래서 ViewModel은 요청의 종료를 기다리지 않고 상태를 전환하며, 취소되거나 대체된 요청의 결과는 반영하지 않습니다.

## 드라이버 그룹

ViewModel은 참가자를 결과와 순위의 유무로 나눠 표시 순서대로 제공합니다. 그룹의 순서, 그룹 안의 정렬과 빈 그룹의 처리는 [완료기준의 드라이버 그룹 항목](CompletionCriteria.md#드라이버-그룹)을 따릅니다.

| 그룹 | 의미 |
| --- | --- |
| `ranked` | 결과와 순위가 있음 |
| `unranked` | 결과는 있으나 순위가 없음 |
| `resultsUnavailable` | 결과 레코드가 없음 |

- 그룹은 결과와 순위의 유무로만 정합니다. 순위와 DNF·DNS·DSQ는 독립적인 값이므로, 상태 때문에 순위를 지우거나 다른 그룹으로 옮기지 않습니다.
- `resultsUnavailable`은 현재 자료에 결과가 없다는 뜻입니다. 향후 제공을 보장하거나 부재 사유를 단정하지 않습니다.
- 인원수는 그룹의 `drivers`에서 계산하고 따로 저장하지 않습니다.

## View의 책임

View는 상태를 표시하고 조회 시점과 화면 이동을 정합니다. 조회·취소 시점, 상태별 표시, 레이스·드라이버 정보의 표시와 이동의 기준은 [완료기준의 화면 항목](CompletionCriteria.md#4-화면)을 따릅니다.

- 레이스 기본 정보는 ViewModel의 `race`를 사용하고 View가 따로 보관하거나 다시 조회하지 않습니다.
- 시즌은 목록이 검증한 `Race.season`을 표시하며 날짜의 연도에서 계산하지 않습니다.
- 날짜는 `Race.startsAt`에 기기 시간대를 적용해 표시만 합니다. `startsAt`과 드라이버 순서를 바꾸지 않습니다.
- 라디오 화면에는 `Race`와 선택한 `RaceDriver`를 전달합니다. `driverNumber`는 한 세션 안에서만 유일하므로 식별에는 `sessionID`와 함께 씁니다.
