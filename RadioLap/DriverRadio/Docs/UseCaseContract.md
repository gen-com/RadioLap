# 드라이버 라디오 UseCase 계약

[기능 목적](../README.md)과 [현재 작업 범위](../AGENTS.md#현재-작업-범위)를 바탕으로, 라디오·랩·순위·스틴트 자료를 정리하고 라디오 기록 시각에 상황을 연결하는 규칙을 정의합니다. 데이터 공급 방식은 [Repository 계약](RepositoryContract.md)에 위임합니다.

## 책임과 입출력

`DriverRadioUseCase`는 네 자료를 각각 조회해 정리하고, 정리한 자료로 교신 무렵의 상황을 연결합니다. 외부 응답을 해석하거나 화면 상태와 재생을 다루지 않습니다. 구현은 `DriverRadioInteractor`입니다.

```swift
nonisolated protocol DriverRadioUseCase: Sendable {
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord]
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap]
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition]
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint]
    func resolveContext(
        recordedAt: Date,
        laps: [DriverLap]?,
        positions: [DriverPosition]?,
        stints: [DriverStint]?
    ) -> RadioContext
}
```

| 항목 | 의미 |
| --- | --- |
| `sessionID`, `driverNumber` | 상세에서 선택한 레이스의 세션과 드라이버 번호입니다. 기본 정보와 최종 결과는 받지 않습니다. |
| 조회 메서드의 반환값 | 정리를 마친 자료입니다. 라디오만 순서를 보장하며, 빈 배열은 정상 결과입니다. |
| `resolveContext` | 이미 정리한 자료로 상황을 연결합니다. 입력의 의미는 [시점 연결](#시점-연결)을 따릅니다. |

- 네 자료는 따로 조회합니다. 한 자료가 늦거나 실패해도 나머지를 먼저 보여 줄 수 있습니다.
- 상황 연결은 조회와 분리합니다. 늦게 도착한 자료가 있으면 다시 조회하지 않고 연결만 다시 계산합니다.
- 정리 전후에 같은 Domain 모델을 사용합니다. 속성의 의미와 필수 여부가 같아 후보 모델을 따로 두지 않습니다.

### 교신 식별자

```swift
nonisolated struct RadioRecordID: Hashable, Sendable {
    let recordedAt: Date
    let recordingURLString: String
}
```

`RadioRecord.id`는 기록 시각과 오디오 URL 문자열로 계산합니다. 그래서 다시 조회해도 같은 교신은 같은 식별자를 갖습니다. 한 세션·드라이버의 화면 안에서만 유일합니다.

## 자료 정리

중복과 충돌의 기준은 자료마다 다릅니다. 세부 기준은 [완료기준의 조회와 정리 항목](CompletionCriteria.md#조회와-정리)을 따릅니다.

| 자료 | 같은 기록으로 보는 기준 | 나머지 값이 다르면 |
| --- | --- | --- |
| 라디오 | 기록 시각과 URL 문자열 | 비교할 다른 값이 없음 |
| 랩 | 랩 번호 | 충돌. 랩 조회 전체 실패 |
| 순위 | 기록 시각 | 충돌. 순위 조회 전체 실패 |
| 스틴트 | 시작 랩, 종료 랩, 컴파운드 | 비교할 다른 값이 없음 |

- 랩과 순위의 충돌은 어느 값이 맞는지 알 수 없어 실패로 처리합니다. 임의로 고르면 교신을 잘못된 상황에 연결할 수 있습니다.
- 스틴트는 범위가 겹쳐도 실패로 처리하지 않습니다. 겹치는 랩의 타이어만 확정할 수 없고, 나머지 랩에는 쓸 수 있기 때문입니다.
- 불완전한 값은 버리거나 다른 레코드로 채우지 않습니다. 연결에 쓸 수 있는지는 시점 연결에서 판단합니다.
- 같은 시각의 교신을 URL순으로 놓는 것은 표시 순서를 고정하기 위해서입니다. 실제 발화 순서를 뜻하지 않습니다.

## 시점 연결

`resolveContext`는 전달받은 자료만으로 교신 무렵의 상황을 계산합니다. 세부 기준은 [완료기준의 상황 연결 항목](CompletionCriteria.md#상황-연결)을 따릅니다.

| 입력 | 의미 |
| --- | --- |
| `recordedAt` | 라디오 기록의 절대 시각입니다. 실제 발화 시각과 다를 수 있습니다. |
| 자료가 `nil` | 아직 조회에 성공한 자료가 없습니다. |
| 자료가 빈 배열 | 조회에 성공했지만 기록이 없습니다. |

같은 세션·드라이버의 자료만 함께 넘기는 것은 호출자의 책임입니다. 각 레코드에는 세션과 드라이버 정보가 없어 UseCase가 확인할 수 없습니다.

### 연결 결과

```swift
nonisolated struct RadioContext: Equatable, Sendable {
    let lap: LapContext
    let position: PositionContext
    let tyre: TyreContext
}

nonisolated enum LapContext: Equatable, Sendable {
    case current(number: Int)
    case lastCompleted(number: Int, endsAt: Date)
    case unavailable
    case conflicting
    case notLoaded
}

nonisolated enum PositionContext: Equatable, Sendable {
    case recorded(position: Int, recordedAt: Date)
    case unavailable
    case notLoaded
}

nonisolated enum TyreContext: Equatable, Sendable {
    case current(compound: String)
    case lastCompleted(compound: String)
    case unavailable
    case conflicting
    case incomplete
    case lapUnavailable
    case stintsNotLoaded
}
```

| 경우 | 의미 |
| --- | --- |
| `current`, `recorded` | 기록 시각에 연결한 값 |
| `lastCompleted` | 기록 시각을 포함하는 랩이 없어, 가장 최근에 끝난 랩으로 연결한 값 |
| `unavailable` | 자료는 있지만 연결할 기록이 없음 |
| `conflicting` | 연결할 값이 여럿이라 하나로 정할 수 없음 |
| `incomplete` | 연결할 스틴트에 컴파운드가 빠져 있음 |
| `notLoaded`, `stintsNotLoaded` | 조회에 성공한 자료가 아직 없음 |
| `lapUnavailable` | 타이어를 연결할 기준 랩을 정하지 못함 |

- 마지막 완료 랩의 종료 시각과 순위의 기록 시각을 함께 담습니다. 화면에서 교신과 얼마나 떨어진 정보인지 보여 주기 위해서입니다.
- 타이어의 기준 랩은 같은 결과의 `lap`입니다. 타이어 결과에 랩 번호를 따로 담지 않습니다.
- 조회 중인지 실패했는지는 담지 않습니다. 그 구분은 ViewModel의 자료별 조회 상태가 맡습니다.

### 랩과 순위

| 대상 | 연결하는 기록 | 없으면 |
| --- | --- | --- |
| 현재 랩 | 시작 이상·종료 미만 구간에 기록 시각이 들어가는 랩 | 마지막 완료 랩을 찾음 |
| 마지막 완료 랩 | 기록 시각 이전 또는 같은 시각에 끝난 가장 최근 랩 | 정보 없음 |
| 순위 | 기록 시각 이전 또는 같은 시각의 가장 최근 기록 | 정보 없음 |

- 랩의 종료 시각은 시작 시각에 소요 시간을 더해 구합니다. OpenF1은 종료 시각을 따로 제공하지 않습니다.
- OpenF1의 랩 시작 시각은 근삿값이라 이웃한 랩이 1초 안팎으로 겹치거나 벌어집니다. 어느 랩인지 추측하지 않고, 겹치면 충돌로, 벌어지면 마지막 완료 랩으로 구분합니다.
- 마지막 완료 랩은 주로 완주한 뒤의 교신에 연결됩니다. 다만 이 결과만으로 레이스가 끝났다고 단정하지 않습니다.
- 순위는 바뀔 때만 기록되므로 오래된 기록도 유효합니다. 교신과의 시간 차이로 제외하지 않습니다.

### 타이어

타이어는 시각이 아니라 랩으로 연결합니다. 스틴트에는 시각이 없고 시작 랩과 종료 랩만 있기 때문입니다. 먼저 정해진 `lap`을 포함하는 스틴트를 찾아 컴파운드를 연결합니다. 연결하지 못한 사유가 여럿일 때의 순서는 [완료기준의 상황 연결 항목](CompletionCriteria.md#상황-연결)을 따릅니다.

- 랩을 정하지 못하면 스틴트 조회에 성공했어도 `lapUnavailable`입니다. 타이어 정보가 없는 것과 랩이 없어 연결하지 못한 것을 화면에서 구분하기 위해서입니다.
- 스틴트가 겹쳐도 컴파운드가 같으면 그대로 제공합니다. 어느 스틴트를 골라도 결과가 같습니다.
- 컴파운드가 다르거나 빠진 스틴트가 겹치면 정상으로 보이는 값만 골라 쓰지 않습니다. 확인된 불확실성을 숨기지 않기 위해서입니다.
- 범위가 없거나 역전된 스틴트는 어느 랩에 해당하는지 추정하지 않습니다.

## 실패와 취소

호출자가 빈 자료, 실패, 취소를 구분할 수 있도록 세 결과를 서로 바꾸지 않습니다. 세부 기준은 [완료기준의 실패와 취소 항목](CompletionCriteria.md#실패와-취소-1)을 따릅니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 조회에 성공했지만 기록이 없음 | 빈 배열 |
| Repository의 조회가 실패함 | Repository가 던진 오류 |
| 랩이나 순위의 값이 충돌함 | UseCase가 던진 오류 |
| 호출 작업이 취소됨 | `CancellationError` |
| 오류와 취소가 겹침 | 오류를 전달하기 전에 취소를 관찰하면 `CancellationError` |

오류의 구체 타입은 공개 계약으로 정하지 않습니다.

취소는 Repository 작업에 전파하지만 하위 작업의 즉시 종료를 보장하지는 않습니다. 늦은 응답을 화면에 반영할지와 최신 요청의 관리는 [화면 상태 계약](PresentationState.md#조회와-취소)의 책임입니다.
