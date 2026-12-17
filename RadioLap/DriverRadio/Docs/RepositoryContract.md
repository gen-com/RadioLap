# 드라이버 라디오 Repository 계약

[기능 목적](../README.md)과 [현재 작업 범위](../AGENTS.md#현재-작업-범위)를 바탕으로, 라디오·랩·순위·스틴트 자료를 제공하는 계약입니다. 중복·충돌 처리와 시점 연결은 [UseCase 계약](UseCaseContract.md)을 따릅니다.

## 책임과 입출력

Repository는 네 자료를 각각 요청하고, 외부 응답을 해석해 도메인 모델로 변환합니다. 중복을 제거하거나 불완전한 값을 고치지 않으며, 반환 순서를 보장하지 않습니다.

```swift
nonisolated protocol DriverRadioRepository: Sendable {
    func fetchRadioRecords(sessionID: Int, driverNumber: Int) async throws -> [RadioRecord]
    func fetchLaps(sessionID: Int, driverNumber: Int) async throws -> [DriverLap]
    func fetchPositions(sessionID: Int, driverNumber: Int) async throws -> [DriverPosition]
    func fetchStints(sessionID: Int, driverNumber: Int) async throws -> [DriverStint]
}
```

| 항목 | 의미 |
| --- | --- |
| `sessionID`, `driverNumber` | 상세에서 선택한 레이스의 세션과 드라이버 번호입니다. 자료 요청 범위를 지정합니다. |
| 빈 배열 | 조회는 성공했으나 해당 기록이 없는 경우입니다. |

- 메서드마다 자기 자료만 읽습니다. 한 자료의 실패나 지연이 다른 자료에 영향을 주지 않게 하기 위해서입니다.
- 오디오 주소에 미리 접속하지 않습니다. 재생할 수 있는지는 사용자가 재생을 요청할 때 확인합니다.
- Provider는 자료 요청과 응답의 해석·변환을 호출자의 액터를 벗어나 실행합니다.

## 반환 모델

UseCase와 같은 도메인 모델을 사용합니다. 후보 모델을 따로 두지 않는 이유는 [UseCase 계약](UseCaseContract.md#책임과-입출력)에 있습니다.

| 모델 | 속성 | 의미 |
| --- | --- | --- |
| `RadioRecord` | `recordedAt`, `recordingURL` | 라디오 기록의 절대 시각과 오디오 주소 |
| `DriverLap` | `number`, `startsAt`, `duration` | 랩 번호, 시작 절대 시각, 소요 시간(초) |
| `DriverPosition` | `recordedAt`, `position` | 순위가 기록된 절대 시각과 순위 |
| `DriverStint` | `startLap`, `endLap`, `compound` | 타이어를 사용한 시작·종료 랩과 컴파운드 |

- Repository는 받은 값을 고치거나 고르지 않습니다. 중복과 충돌, 랩이나 스틴트를 연결에 쓸 수 있는지는 UseCase가 판단합니다.
- 요청한 세션·드라이버와의 일치는 Repository가 확인을 끝냅니다. UseCase가 다시 확인하지 않으므로 모델에 두 식별자를 담지 않습니다.
- `compound`가 `nil`이어도 원본에 값이 없었다고 단정할 수 없습니다. UseCase가 공백뿐인 값도 `nil`로 정리하기 때문입니다.

## 자료 요청

Repository는 요청한 세션과 드라이버로 걸러 네 자료를 각각 요청합니다. OpenF1 Provider가 세션 11388의 3번 드라이버에 보내는 요청은 다음과 같습니다.

```http
GET https://api.openf1.org/v1/team_radio?session_key=11388&driver_number=3
GET https://api.openf1.org/v1/laps?session_key=11388&driver_number=3
GET https://api.openf1.org/v1/position?session_key=11388&driver_number=3
GET https://api.openf1.org/v1/stints?session_key=11388&driver_number=3
```

선택의 세부 기준은 [완료기준의 요청과 선택 항목](CompletionCriteria.md#요청과-선택)을 따릅니다. API 정보는 [OpenF1 문서](https://openf1.org/docs/)를 참고합니다.

- OpenF1 응답은 이미 요청한 드라이버로 걸러져 있어야 합니다. 다른 세션이나 드라이버의 자료가 섞여 있으면 골라 쓰지 않고 전체 실패로 봅니다.
- 데모 Provider는 세션 전체 자료에서 요청한 드라이버를 고릅니다. 그래서 다른 드라이버의 레코드가 있는 것은 정상이지만, 드라이버 번호를 해석할 수 없으면 고를 수 없으므로 전체 실패로 봅니다.
- 두 Provider는 같은 DTO로 응답을 해석합니다. 데모 자료로 확인한 해석 규칙이 실제 응답에도 똑같이 적용되게 하기 위해서입니다.

요청 조립과 전송, 오류·취소 전달은 [네트워킹](../../../docs/NETWORKING.md)을 따릅니다. 실제 API 요청이 실패해도 데모 자료로 대체하지 않습니다.

## 사용 필드

Repository가 읽는 필드는 아래가 전부입니다. 그 밖의 필드는 응답에 있어도 사용하지 않습니다.

| 자료 | 원본 필드 | 모델에서의 쓰임 | 필수 |
| --- | --- | --- | --- |
| 공통 | `session_key`, `driver_number` | 요청 대상과의 일치 확인. 모델에 담지 않습니다. | 예 |
| `team_radio` | `date`, `recording_url` | `recordedAt`, `recordingURL` | 예 |
| `laps` | `lap_number` | `number` | 예 |
| `laps` | `date_start`, `lap_duration` | `startsAt`, `duration` | 아니요 |
| `position` | `date`, `position` | `recordedAt`, `position` | 예 |
| `stints` | `lap_start`, `lap_end`, `compound` | `startLap`, `endLap`, `compound` | 아니요 |

누락·null·타입 오류의 처리는 [완료기준의 해석과 보존 항목](CompletionCriteria.md#해석과-보존)을 따르며, 다음 원칙에서 나옵니다.

- 선택 필드는 없어도 나머지 정보를 쓸 수 있는 값입니다. 시간이 없는 랩도 번호를 확인할 수 있으므로 버리지 않습니다.
- 선택 필드라도 값이 잘못됐으면 `nil`로 바꾸지 않습니다. 해석하지 못한 것을 정보가 없는 것으로 숨기지 않기 위해서입니다.
- 오디오 주소의 형식을 따로 검사하지 않습니다. 형식이 맞아도 재생된다는 보장이 없고, 재생 실패는 재생 객체가 알립니다.
- 컴파운드를 정해진 종류로 제한하지 않습니다. 모르는 이름이 와도 그대로 보여 줄 수 있습니다.

## 실패와 취소

호출자가 빈 자료, 실패, 취소를 구분할 수 있도록 세 결과를 서로 바꾸지 않습니다. 세부 기준은 [완료기준의 실패와 취소 항목](CompletionCriteria.md#실패와-취소)을 따릅니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 조회에 성공했지만 기록이 없음 | 빈 배열 |
| 통신·HTTP 오류, 자료 읽기 실패, 응답의 해석 실패, 요청과 다른 세션·드라이버의 자료 | 오류 |
| 호출 작업이 취소됨, 자료 공급이 취소를 전달함 | `CancellationError` |
| 오류와 취소가 겹침 | 오류를 전달하기 전에 취소를 관찰하면 `CancellationError` |

오류의 구체 타입은 공개 계약으로 정하지 않습니다. 오류를 사용자에게 어떻게 안내할지는 Presentation의 책임입니다.

취소는 전송에 전파합니다. 다만 결과를 반환하기 직전의 확인 뒤에 일어난 취소는 놓칠 수 있으며, 늦은 응답을 화면에 반영할지는 [화면 상태 계약](PresentationState.md#조회와-취소)이 정합니다.
