# 레이스 목록 UseCase 계약

[기능 목적](../README.md)과 [현재 작업 범위](../AGENTS.md#현재-작업-범위)를 바탕으로, 목록에 제공할 레이스의 선별·정제·최신순 정렬을 정의합니다. 데이터 공급 방식은 [Repository 계약](RepositoryContract.md)에 위임합니다.

## 책임과 입출력

`RaceListUseCase`는 Repository가 제공한 후보를 선별·정제해 최신순 레이스 목록을 제공합니다. 구현은 `RaceListInteractor`입니다.

```swift
nonisolated protocol RaceListUseCase: Sendable {
    func fetchRaces(
        year: Int,
        endedBefore: Date
    ) async throws -> [Race]
}
```

| 항목 | 의미 |
| --- | --- |
| `year` | 조회할 시즌. Repository의 `fetchRaceCandidates(year:)`에 전달하고 최종 반환 대상도 이 시즌인지 확인합니다. |
| `endedBefore` | 종료 여부를 판단할 절대 시각. 호출자가 조회 시작 시점의 시각을 전달하며 UseCase는 현재 시각을 별도로 읽지 않습니다. |
| `[Race]` | 선별·정제·중복 처리를 마치고 최신순으로 정렬한 레이스 목록입니다. |
| 빈 배열 | 후보가 없거나 선별·정제 후 남은 레이스가 없는 정상 결과입니다. |

입력인 `RaceCandidate`의 속성과 nil의 의미는 [후보 모델 계약](RepositoryContract.md#후보-모델의-의미)을 따릅니다.

반환 모델은 다음과 같습니다.

```swift
nonisolated struct Race: Identifiable, Hashable, Sendable {
    let sessionID: Int
    let season: Int
    let name: String
    let startsAt: Date
    let location: String?

    var id: Int { sessionID }
}
```

`season`은 요청 시즌 및 연결 대회와 일치함을 확인한 세션의 값입니다. 날짜에서 계산하거나 요청 시즌으로 보충하지 않습니다. `location`이 nil이면 장소 정보가 없다는 뜻입니다. 날짜 표시 문자열과 화면 상태는 포함하지 않습니다.

## 선별과 정제

요청한 시즌의 종료된 레이스만 목록에 포함합니다. 후보별 제외 조건은 [완료기준의 UseCase 항목](CompletionCriteria.md#2-usecase)을 따르며, 다음 원칙에서 나옵니다.

- 확인할 수 없는 값을 요청 시즌이나 false 같은 기본값으로 보충하지 않습니다. 불확실한 정보로 레이스를 만들어 보여 주지 않습니다.
- 하나의 후보와 그 후보에 연결된 대회 정보만으로 레이스를 구성합니다. 서로 다른 후보의 값을 합쳐 새 레이스를 만들지 않습니다.
- 한 후보의 제외는 전체 실패가 아니며, 다른 식별자의 레이스에 영향을 주지 않습니다.
- 결과 확정·라디오 준비 여부는 포함 조건으로 사용하지 않습니다. 그 자료의 조회는 다음 화면의 책임입니다.

## 중복과 정보 충돌

같은 `sessionID`의 후보가 여러 개면 값이 서로 어떻게 다른지에 따라 처리합니다. 세부 기준은 [완료기준의 UseCase 항목](CompletionCriteria.md#2-usecase)을 따릅니다.

| 경우 | 판단 | 처리 |
| --- | --- | --- |
| 값이 nil이거나 이름이 비어 있음 | 정보 부족 | 그 후보만 제외 |
| 대회 시즌과 세션 시즌이 다름 | 유효하지 않은 연결 | 그 연결 정보만 사용하지 않음 |
| 같은 속성에 확인 가능한 값이 서로 다름 | 충돌 | 레이스 전체 제외 |
| 장소만 서로 다름 | 선택 정보의 충돌 | 레이스는 유지, 장소는 nil |

충돌은 어느 값이 맞는지 알 수 없다는 뜻이므로 한쪽을 고르지 않습니다. 그래서 충돌 검사를 불완전한 후보의 제거와 표시 대상 선별보다 먼저 적용합니다. 먼저 걸러내면 취소와 비취소, 서로 다른 시즌 중 유리한 후보만 남기 때문입니다.

장소가 nil인 결과를 어떻게 안내할지는 [화면 상태 계약](PresentationState.md#view의-책임)의 책임입니다.

## 반환 보장

호출자는 반환 목록을 다시 정렬하거나 걸러내지 않고 그대로 사용할 수 있습니다. 세부 기준은 [완료기준의 UseCase 항목](CompletionCriteria.md#2-usecase)을 따릅니다.

- `startsAt` 내림차순이며, 같으면 `sessionID` 오름차순입니다.
- `sessionID`는 중복되지 않습니다.
- 제외할 항목만 있으면 실패가 아니라 빈 배열입니다.
- 후보와 `linkedMeetings`의 입력 순서는 결과에 영향을 주지 않습니다.

`RaceListInteractor`는 조회·선별·정제·정렬을 호출자의 액터를 벗어나 실행합니다. 후보 수만큼 늘어나는 작업으로 메인 스레드를 막지 않기 위함입니다.

## 실패와 취소

호출자가 빈 결과, 조회 실패, 취소를 구분할 수 있도록 세 결과를 서로 바꾸지 않습니다. 세부 기준은 [완료기준의 UseCase 항목](CompletionCriteria.md#2-usecase)을 따릅니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 후보가 없거나 모두 제외됨 | 빈 배열 |
| Repository의 조회 전체가 실패함 | Repository가 던진 오류 |
| 호출 작업이 취소됨 | `CancellationError` |

취소는 Repository 작업에 전파하지만 하위 작업의 즉시 종료를 보장하지는 않습니다. 늦은 응답을 화면에 반영할지와 최신 요청의 관리는 [화면 상태 계약](PresentationState.md#조회와-취소)의 책임입니다.
