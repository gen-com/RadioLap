# 레이스 상세 Repository 계약

[기능 목적](../README.md)과 [현재 작업 범위](../AGENTS.md#현재-작업-범위)를 바탕으로, 상세 구성 전 후보를 제공하는 계약입니다. 정규화·중복 처리와 상세 구성은 [UseCase 계약](UseCaseContract.md)을 따릅니다.

## 책임과 입출력

Repository는 참가자와 결과 자료를 요청하고, 외부 응답을 해석·연결하여 도메인 모델로 변환합니다. 문자열을 정규화하거나 중복을 제거하지 않으며, 반환 순서를 보장하지 않습니다.

```swift
nonisolated protocol RaceDetailRepository: Sendable {
    func fetchRaceDetailCandidate(sessionID: Int) async throws -> RaceDetailCandidate
}
```

| 항목 | 의미 |
| --- | --- |
| `sessionID` | 목록에서 선택한 레이스의 세션 식별자. 자료 요청 범위를 지정합니다. 레이스의 기본 정보는 UseCase가 보존하므로 전달하지 않습니다. |
| `RaceDetailCandidate` | 외부 응답 형식과 독립적인 정제 전 도메인 모델. 중복과 연결되지 않은 결과를 보존합니다. |
| 빈 후보 | 조회는 성공했으나 참가자와 결과가 모두 없는 경우입니다. |

## RaceDetailCandidate의 구성

`RaceDetailCandidate`는 Repository가 제공하고 UseCase가 검증·정리하는 도메인 모델입니다. 다음 속성과 타입을 사용합니다.

```swift
nonisolated struct RaceDetailCandidate: Equatable, Sendable {
    let drivers: [Driver]
    let unmatchedResults: [UnmatchedResult]

    nonisolated struct Driver: Equatable, Sendable {
        let driverNumber: Int
        let name: String
        let acronym: String?
        let teamName: String?
        let results: [RaceResult]
    }

    nonisolated struct UnmatchedResult: Equatable, Sendable {
        let driverNumber: Int
        let result: RaceResult
    }
}
```

| 속성 | 의미와 변환 기준 |
| --- | --- |
| `drivers` | 해당 세션의 참가자 레코드. 같은 번호의 레코드가 여러 개여도 모두 담습니다. |
| `unmatchedResults` | 같은 번호의 참가자가 없는 결과. 정합성은 UseCase가 판단하므로 버리지 않습니다. |
| `Driver.name` | 드라이버 이름 원문. 빈 문자열과 공백도 그대로 둡니다. |
| `Driver.acronym`, `Driver.teamName` | 약칭과 팀 이름 원문. 누락·null은 nil이며 빈 문자열과 공백은 그대로 둡니다. |
| `Driver.results` | 같은 번호의 모든 결과. 빈 배열은 결과 미제공이며, 결과가 있고 `position`만 nil인 순위 없음과 구분합니다. |

`RaceResult`는 최종 모델과 함께 쓰며 선언은 [UseCase 계약](UseCaseContract.md#책임과-입출력)에 있습니다.

변환의 세부 기준은 [완료기준의 Repository 항목](CompletionCriteria.md#1-repository)을 따르며, 다음 원칙에서 나옵니다.

- Repository는 받은 값을 고치거나 고르지 않습니다. 정규화와 중복·충돌 판단은 [UseCase 계약](UseCaseContract.md#중복과-결과-구성)이 정하므로 원문 문자열과 중복 레코드를 그대로 전달합니다.
- 요청 세션과의 일치는 Repository가 확인을 끝냅니다. UseCase가 다시 확인하지 않으므로 후보 모델에 `session_key`를 포함하지 않습니다.
- 후보 모델에 JSON 구조, 외부 필드명, 화면 표시 문자열을 노출하지 않습니다. 세션·대회 정보와 레이스의 기본 정보도 포함하지 않습니다.

## 요청과 연결

Repository는 요청한 세션의 참가자와 결과 자료를 얻어 `session_key`와 `driver_number`로 연결합니다. 두 요청은 서로의 결과에 의존하지 않으며 드라이버마다 추가 요청하지 않습니다. OpenF1 Provider가 세션 11436에 보내는 요청은 다음과 같습니다.

```http
GET https://api.openf1.org/v1/drivers?session_key=11436
GET https://api.openf1.org/v1/session_result?session_key=11436
```

연결과 변환의 세부 기준은 [완료기준의 Repository 항목](CompletionCriteria.md#1-repository)을 따릅니다. API 정보는 [OpenF1 문서](https://openf1.org/docs/)를 참고합니다.

- 요청과 다른 세션의 자료가 섞여 있으면 골라 쓰지 않고 전체 실패로 봅니다. 참가자가 없는 결과는 버리지 않고 `unmatchedResults`에 그대로 전달합니다.
- 한 자료의 조회 실패를 결과 미제공이나 빈 참가자로 바꾸지 않습니다. 둘 중 하나라도 얻지 못하면 전체 실패입니다.
- 두 응답이 같은 시점의 자료라는 것은 보장하지 않습니다. 해당 조회에서 얻은 자료를 그대로 연결합니다.
- Provider는 자료 요청과 응답의 해석·연결·변환을 호출자의 액터를 벗어나 실행합니다.

요청 조립과 전송, 오류·취소 전달은 [네트워킹](../../../docs/NETWORKING.md)을 따릅니다. 실제 API 요청이 실패해도 데모 자료로 대체하지 않습니다.

## 사용 필드

Repository가 읽는 필드는 아래가 전부입니다. 그 밖의 필드는 응답에 있어도 사용하지 않습니다.

| 원본 필드 | 후보에서의 쓰임 |
| --- | --- |
| `drivers.session_key`, `session_result.session_key` | 요청한 세션과의 일치 확인. 후보에 담지 않습니다. |
| `drivers.driver_number`, `session_result.driver_number` | `driverNumber`. 참가자와 결과를 연결합니다. |
| `drivers.full_name` | `Driver.name` |
| `drivers.name_acronym` | `Driver.acronym` |
| `drivers.team_name` | `Driver.teamName` |
| `session_result.position` | `RaceResult.position` |
| `session_result.dnf`, `dns`, `dsq` | `RaceResult.didNotFinish`, `didNotStart`, `isDisqualified` |

필드별 필수 여부와 누락·null·타입 오류의 처리는 [완료기준의 Repository 항목](CompletionCriteria.md#1-repository)을 따르며, 다음 원칙에서 나옵니다.

- 필수 여부와 타입은 이 앱이 정한 수용 조건입니다. OpenF1이 모든 응답에서 보장하는 형식이 아니며, 테스트 자료의 표본 값이 규칙을 대신하지 않습니다.
- 실제 자료에 순위가 없는 결과가 있으므로 순위는 선택으로 받습니다. OpenF1의 [결과 수집 코드](https://github.com/br-g/openf1/blob/main/src/openf1/services/f1_scraping/session_result.py)가 실격·미분류·빈 순위 칸을 값 없음으로 바꾸기 때문입니다. `"RT"`처럼 순위 자리에 다른 표기가 오는 결과도 있어, 정수가 아닌 값은 순위 없음으로 봅니다. 세 상태는 빠진 값을 false로 채우면 문제없는 결과로 보이므로 필수로 받습니다.
- 결과는 공식 발표 뒤에 제공됩니다. 레이스가 끝난 뒤에도 결과가 아직 없을 수 있으므로, 결과가 없는 참가자를 버리지 않고 결과 미제공으로 전달합니다.

## 실패와 취소

호출자가 빈 후보, 실패, 취소를 구분할 수 있도록 세 결과를 서로 바꾸지 않습니다. 세부 기준은 [완료기준의 Repository 항목](CompletionCriteria.md#1-repository)을 따릅니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 참가자와 결과가 모두 없음 | 빈 `RaceDetailCandidate` |
| 통신·HTTP 오류, 자료 읽기 실패, 응답의 해석 실패, 요청과 다른 세션의 자료 | 오류 |
| 호출 작업이 취소됨, 자료 공급이 취소를 전달함 | `CancellationError` |
| 오류와 취소가 겹침 | 오류를 전달하기 전에 취소를 관찰하면 `CancellationError` |

오류의 구체 타입과, 실패가 여럿일 때 어느 오류를 전달할지는 공개 계약으로 정하지 않습니다. 오류를 사용자에게 어떻게 안내할지는 Presentation의 책임입니다.

취소는 전송에 전파합니다. 다만 결과를 반환하기 직전의 확인 뒤에 일어난 취소는 놓칠 수 있으며, 늦은 응답을 화면에 반영할지는 [화면 상태 계약](PresentationState.md#조회와-취소)이 정합니다.
