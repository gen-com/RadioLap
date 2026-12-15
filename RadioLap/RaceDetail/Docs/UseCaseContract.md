# 레이스 상세 UseCase 계약

[기능 목적](../README.md)과 [현재 작업 범위](../AGENTS.md#현재-작업-범위)를 바탕으로, 참가자·결과 후보의 검증·정규화·중복 처리와 상세의 구성을 정의합니다. 데이터 공급 방식은 [Repository 계약](RepositoryContract.md)에 위임합니다.

## 책임과 입출력

`RaceDetailUseCase`는 Repository가 제공한 후보를 검증·정리하고, 목록에서 선택한 Race와 함께 상세를 제공합니다. 외부 응답을 해석하거나 화면 상태·그룹을 만들지 않습니다. 구현은 `RaceDetailInteractor`입니다.

```swift
nonisolated protocol RaceDetailUseCase: Sendable {
    func fetchRaceDetail(race: Race) async throws -> RaceDetail
}
```

| 항목 | 의미 |
| --- | --- |
| `race` | 목록에서 선택한 레이스. 구성과 선별 보장은 [목록 UseCase 계약](../../RaceList/Docs/UseCaseContract.md)을 따릅니다. Repository에는 `race.sessionID`만 전달합니다. |
| `RaceDetail` | 입력 Race와, 정규화·중복 처리를 마친 참가자 목록입니다. 참가자의 순서는 보장하지 않습니다. |
| 빈 `drivers` | 참가자와 결과가 모두 없는 정상 결과입니다. |

입력인 `RaceDetailCandidate`의 구성은 [후보 모델 계약](RepositoryContract.md#racedetailcandidate의-구성)을 따릅니다.

반환 모델은 다음과 같습니다.

```swift
nonisolated struct RaceDetail: Equatable, Sendable {
    let race: Race
    let drivers: [RaceDriver]
}

nonisolated struct RaceDriver: Identifiable, Hashable, Sendable {
    let driverNumber: Int
    let name: String
    let acronym: String?
    let teamName: String?
    let result: RaceResult?

    var id: Int { driverNumber }
}

nonisolated struct RaceResult: Hashable, Sendable {
    let position: Int?
    let didNotFinish: Bool
    let didNotStart: Bool
    let isDisqualified: Bool
}
```

- `RaceDetail.race`는 입력 Race를 그대로 담습니다. 기본 정보를 속성별로 복제하지 않습니다.
- `RaceDriver`는 한 세션의 참가자이며 영구 드라이버 프로필이 아닙니다. 번호와 팀은 해당 세션의 값입니다.
- `driverNumber`는 한 상세 안에서만 유일합니다. 다른 화면으로 넘길 때는 `sessionID`와 함께 씁니다.
- 외부 DTO, 연결 키, 인원수, 그룹, 표시 문자열과 화면 상태는 포함하지 않습니다.

## 기본 정보 보존과 결과 정합성

상세는 목록과 Repository가 이미 확정한 것을 다시 판단하지 않고, 받은 후보의 정합성만 확인합니다. 세부 기준은 [완료기준의 UseCase 항목](CompletionCriteria.md#2-usecase)을 따릅니다.

| 대상 | 확정하는 곳 | 상세 UseCase의 처리 |
| --- | --- | --- |
| Race의 기본 정보 | 목록 | 입력 Race를 그대로 보존합니다. 다시 조회하거나 정규화하지 않습니다. |
| 레이스 세션 여부, 취소, 시즌 일치, 종료 여부 | 목록 | 다시 판정하지 않습니다. |
| 요청 세션과의 일치, 참가자와 결과의 연결 | Repository | 연결된 후보를 그대로 사용합니다. |
| 참가자에 연결되지 않은 결과 | 상세 UseCase | 전체 실패로 처리합니다. 참가자를 만들어 내거나 결과를 버리지 않습니다. |

## 문자열 정규화

조회한 참가자의 표시 문자열은 앞뒤 공백만 정리하고 내용은 바꾸지 않습니다. 세부 기준은 [완료기준의 문자열 정규화 항목](CompletionCriteria.md#문자열-정규화)을 따릅니다.

| 대상 | 구분 | 정리 후 빈 값이면 |
| --- | --- | --- |
| 드라이버 이름 | 필수 정보 | 전체 실패 |
| 약칭, 팀 이름 | 선택 정보 | nil로 두고 참가자를 유지 |

대소문자, 악센트, 구두점과 문자열 안쪽의 공백은 제공된 그대로 둡니다. 표기를 고치거나 약칭의 길이를 맞추지 않고, 이름에서 약칭을 만들지도 않습니다.

## 중복과 결과 구성

같은 드라이버 번호의 레코드를 모아 번호마다 참가자 하나를 만듭니다. 비교는 정규화한 값으로 합니다. 세부 기준은 완료기준의 [중복과 충돌](CompletionCriteria.md#중복과-충돌), [결과와 빈 참가자](CompletionCriteria.md#결과와-빈-참가자) 항목을 따릅니다.

| 경우 | 판단 | 처리 |
| --- | --- | --- |
| 같은 번호의 레코드가 사용하는 값에서 모두 같음 | 동일 중복 | 하나로 합칩니다. |
| 같은 번호의 레코드가 이름·약칭·팀 이름이나 결과에서 다름 | 충돌 | 전체 실패로 처리합니다. |
| 참가자에게 결과 레코드가 없음 | 결과 미제공 | `result`를 nil로 둡니다. |
| 결과는 있으나 순위가 없음 | 순위 없음 | `result.position`만 nil로 둡니다. |

- 목록과 달리 문제가 있는 레코드만 빼고 나머지를 성공시키지 않습니다. 정상 레코드가 함께 있어도 충돌을 숨기지 않습니다.
- 결과 미제공은 사실 그대로 전달합니다. 미발표·미출발·미완주로 단정하지 않습니다.
- 순위와 DNF·DNS·DSQ는 서로 독립적인 값입니다. 실제 자료에 순위와 DNF가 함께 있는 결과와, 세 상태 없이 순위만 없는 결과가 있으므로 한쪽으로 다른 쪽을 추정하지 않습니다.

`RaceDetailInteractor`는 조회·검증·정규화·중복 처리를 호출자의 액터를 벗어나 실행합니다. 참가자 수만큼 늘어나는 작업으로 메인 스레드를 막지 않기 위함입니다.

## 실패와 취소

호출자가 빈 참가자, 실패, 취소를 구분할 수 있도록 세 결과를 서로 바꾸지 않습니다. 세부 기준은 [완료기준의 UseCase 항목](CompletionCriteria.md#2-usecase)을 따릅니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 참가자와 결과가 모두 없음 | 빈 `drivers`를 담은 `RaceDetail` |
| Repository의 조회가 실패함 | Repository가 던진 오류 |
| 미연결 결과, 필수 이름 부재, 충돌 | UseCase가 던진 오류 |
| 호출 작업이 취소됨 | `CancellationError` |
| 오류와 취소가 겹침 | 오류를 전달하기 전에 취소를 관찰하면 `CancellationError` |

오류의 구체 타입은 공개 계약으로 정하지 않습니다.

취소는 Repository 작업에 전파하지만 하위 작업의 즉시 종료를 보장하지는 않습니다. 늦은 응답을 화면에 반영할지와 최신 요청의 관리는 [화면 상태 계약](PresentationState.md#조회와-취소)의 책임입니다.
