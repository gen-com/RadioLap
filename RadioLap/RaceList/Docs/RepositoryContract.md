# 레이스 목록 Repository 계약

[기능 목적](../README.md)과 [현재 작업 범위](../AGENTS.md#현재-작업-범위)를 바탕으로, 목록 정제 전 후보 데이터를 제공하는 계약입니다. 선별·정제·최신순 정렬은 [UseCase 계약](UseCaseContract.md)을 따릅니다.

## 책임과 입출력

Repository는 데이터를 요청하고, 외부 응답을 해석·연결하여 도메인 모델로 변환합니다. 목록 포함 여부를 결정하거나 중복을 제거하지 않으며, 반환 순서를 보장하지 않습니다.

```swift
nonisolated protocol RaceListRepository: Sendable {
    func fetchRaceCandidates(year: Int) async throws -> [RaceCandidate]
}
```

| 항목 | 의미 |
| --- | --- |
| `year` | 요청할 시즌. 데이터 요청 범위를 지정하며 기기 시간대에 영향을 받지 않습니다. 반환할 레이스의 시즌 확인은 UseCase가 수행합니다. |
| `[RaceCandidate]` | 외부 응답 형식과 독립적인 정제 전 도메인 모델 목록. 정보 누락과 중복을 보존합니다. |
| 빈 배열 | 조회는 성공했으나 제공할 후보 데이터가 없는 경우입니다. |

`endedBefore`는 Repository 입력에 포함하지 않습니다. 현재 시각을 별도로 읽거나 종료 여부를 판단하지 않습니다.

## 데이터 요청과 연결

OpenF1 Provider는 요청한 시즌의 대회와 세션 자료를 조회하고 `meeting_key`로 연결합니다. 두 요청은 서로의 결과에 의존하지 않으며 레이스마다 추가 요청하지 않습니다. 2026 시즌의 요청 예시는 다음과 같습니다.

```http
GET https://api.openf1.org/v1/meetings?year=2026
GET https://api.openf1.org/v1/sessions?year=2026&session_name=Race
```

연결과 변환의 세부 기준은 [완료기준의 Repository 항목](CompletionCriteria.md#1-repository)을 따릅니다. API 정보는 [OpenF1 문서](https://openf1.org/docs/)를 참고합니다.

- 요청에 레이스 세션 조건을 넣더라도 최종 선별은 UseCase가 보장합니다. Repository는 받은 후보를 종료 여부·정보 유효성·중복을 이유로 제거하지 않습니다.
- 연결되는 대회가 없거나 여러 개여도 임의로 고르거나 버리지 않고 `linkedMeetings`에 그대로 전달합니다.
- Provider는 자료 요청과 응답의 해석·연결·변환을 호출자의 액터를 벗어나 실행합니다.

요청 조립과 전송, 오류·취소 전달은 [네트워킹](../../../docs/NETWORKING.md)을 따릅니다. 실제 API 요청이 실패해도 데모 자료로 대체하지 않습니다.

## 후보 모델의 의미

`RaceCandidate`는 Repository가 제공하고 UseCase가 선별·정제하는 도메인 모델입니다. 다음 속성과 타입을 사용합니다.

```swift
nonisolated struct RaceCandidate: Equatable, Sendable {
    let sessionID: Int?
    let season: Int?
    let kind: RaceSessionKind?
    let isCancelled: Bool?
    let startsAt: Date?
    let endsAt: Date?
    let location: String?
    let linkedMeetings: [RaceMeetingCandidate]
}

nonisolated struct RaceMeetingCandidate: Equatable, Sendable {
    let name: String?
    let season: Int?
    let isCancelled: Bool?
}

nonisolated enum RaceSessionKind: Equatable, Sendable {
    case race
    case other
}
```

| 속성 | 의미와 변환 기준 |
| --- | --- |
| `sessionID` | 세션의 `session_key`. 식별할 수 없으면 nil로 표현합니다. 레이스 식별과 중복 판단에 사용합니다. |
| `season` | 세션의 시즌. 확인할 수 없으면 nil로 표현합니다. 요청 시즌과의 일치는 UseCase가 판단합니다. |
| `kind` | 레이스 세션이면 race, 연습·예선·스프린트처럼 레이스 세션이 아님을 확인하면 other입니다. 누락되거나 판별할 수 없으면 nil이며, 알 수 없는 값을 other로 간주하지 않습니다. |
| `isCancelled` | 세션 취소 여부. 확인할 수 없으면 nil로 표현하며 임의로 false로 채우지 않습니다. |
| `startsAt`, `endsAt` | 세션의 시작·종료 절대 시각. 대회 주말 시작일과 구분하며, 누락·null은 nil입니다. |
| `location` | 세션의 장소. 누락·null·빈 문자열은 nil로 정규화합니다. |
| `linkedMeetings` | 해당 세션에 연결된 모든 대회 정보. 전체 대회 목록이 아니며, 연결이 없으면 빈 배열입니다. |

`RaceMeetingCandidate.name`은 연결된 대회의 이름이며 누락·null은 nil입니다. 빈 문자열과 공백뿐인 이름은 그대로 보존합니다. `season`과 `isCancelled`는 대회의 시즌과 취소 여부이며, 확인할 수 없으면 nil로 표현합니다.

변환의 세부 기준은 [완료기준의 Repository 항목](CompletionCriteria.md#1-repository)을 따르며, 다음 원칙에서 나옵니다.

- Optional은 응답에 없거나 의미를 판별할 수 없는 값을 표현합니다. nil을 기본값으로 채우지 않고, 값이 없거나 시각의 앞뒤가 맞지 않는다는 이유로 후보를 버리지 않습니다. 후보의 제외 여부는 [UseCase 계약](UseCaseContract.md#선별과-정제)이 정합니다.
- 대회 연결은 Repository가 `meeting_key`로 끝냅니다. UseCase가 다시 연결하지 않으므로 후보 모델에 `meeting_key`를 포함하지 않습니다.
- 후보 모델에 JSON 구조, 외부 필드명, 화면 표시 문자열을 노출하지 않습니다.

## 전체 실패와 취소

값이 없는 것과 값을 해석하지 못한 것을 구분합니다. 누락·null이면 그 값만 nil로 두고 후보를 유지합니다. 값이 있는데 해석할 수 없으면 하나뿐이라도 조회 전체의 실패로 전달합니다. 응답 형식이 바뀐 것을 빈 목록으로 숨기지 않기 위해서입니다. 세부 기준은 [완료기준의 Repository 항목](CompletionCriteria.md#1-repository)을 따릅니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 제공할 후보가 없음 | 빈 배열 |
| 통신·HTTP 오류, 응답의 해석 실패, 파일 읽기 실패 | 오류 |
| 호출 작업이 취소됨 | `CancellationError` |

오류를 사용자에게 어떻게 안내할지는 Presentation의 책임입니다.
