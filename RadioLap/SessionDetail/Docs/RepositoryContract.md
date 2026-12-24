# 세션 상세 Repository 계약

한 세션의 드라이버와 결과를 제공하는 계약입니다. 보여 줄 순서는 [UseCase 계약](UseCaseContract.md)을 따릅니다.

## 책임과 입출력

Repository는 드라이버와 결과 자료를 요청하고, 응답을 해석·연결하여 도메인 모델로 변환합니다. 취소·종료 여부와 세션의 종류는 [대회 목록](../../MeetingList/Docs/UseCaseContract.md)이 이미 확인했으므로 다시 판단하지 않습니다.

```swift
nonisolated protocol SessionDetailRepository: Sendable {
    func fetchDrivers(sessionID: Int) async throws -> [SessionDriver]
}
```

| 항목 | 의미 |
| --- | --- |
| `sessionID` | 자료를 요청할 세션입니다. 목록에서 선택한 `Session.id`입니다. |
| `[SessionDriver]` | 결과가 연결된 드라이버 목록입니다. 순서는 보장하지 않습니다. |
| 빈 배열 | 조회는 성공했으나 드라이버가 없는 경우입니다. |

## 데이터 요청과 연결

세션의 드라이버와 결과를 한 번씩 요청하고 `driver_number`로 연결합니다. 드라이버마다 추가로 요청하지 않습니다.

```http
GET https://api.openf1.org/v1/drivers?session_key=11436
GET https://api.openf1.org/v1/session_result?session_key=11436
```

요청·해석·연결은 호출자의 액터를 벗어나 실행합니다. 요청 조립과 전송은 [네트워킹](../../../docs/NETWORKING.md)을 따르며, 요청이 실패해도 데모 자료로 대체하지 않습니다.

## 모델의 의미

```swift
nonisolated struct SessionDriver: Identifiable, Hashable, Sendable {
    let driverNumber: Int
    let name: String
    let acronym: String?
    let teamName: String?
    let result: SessionResult?

    var id: Int { driverNumber }
}

nonisolated struct SessionResult: Hashable, Sendable {
    let position: Int?
    let didNotFinish: Bool
    let didNotStart: Bool
    let isDisqualified: Bool
}
```

| 속성 | 의미 |
| --- | --- |
| `SessionDriver.driverNumber` | 드라이버 번호입니다. 한 세션 안에서만 유일하므로 다른 화면으로 넘길 때는 `Session.id`와 함께 씁니다. |
| `name`, `acronym`, `teamName` | 해당 세션 자료의 이름, 약칭, 팀 이름입니다. 제공된 그대로 사용합니다. |
| `result` | 드라이버의 결과입니다. 결과 자료가 없으면 nil입니다. |
| `SessionResult.position` | 결과 자료의 순위입니다. 순위가 없거나 정수가 아니면 nil입니다. |
| `didNotFinish`, `didNotStart`, `isDisqualified` | 결과 자료의 `dnf`, `dns`, `dsq`입니다. |

결과는 드라이버 없이 존재하지 않으므로 드라이버가 자기 결과를 갖습니다. 결과가 없는 것과 결과는 있지만 순위가 없는 것을 구분하며, 없는 결과를 미출발이나 미완주로 바꾸지 않습니다.

순위와 세 상태는 서로 독립적인 값입니다. 순위와 `dnf`가 함께 있는 결과와, 세 상태 없이 순위만 없는 결과가 모두 있으므로 한쪽으로 다른 쪽을 추정하지 않습니다.

## 필수 값과 선택 값

| 구분 | 값 | 없으면 |
| --- | --- | --- |
| 필수 | 드라이버의 세션 식별자·번호·이름, 결과의 세션 식별자·번호·세 상태 | 조회 전체가 실패 |
| 선택 | 약칭, 팀 이름, 순위 | nil |

- 목록과 달리 필수 값이 없는 드라이버만 빼지 않습니다. 한 명이 빠진 결과가 완전한 결과처럼 보이기 때문입니다.
- 값이 있는데 타입이 맞지 않으면 조회 전체가 실패합니다. 순위만 예외로, `"RT"`처럼 정수가 아닌 값이 실제로 있어 순위 없음으로 봅니다.

## 전체 실패와 취소

드라이버와 결과 중 하나라도 얻지 못하면 전체 실패입니다. 결과 조회의 실패를 결과가 없는 것으로 바꾸지 않습니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 드라이버가 없음 | 빈 배열 |
| 통신·HTTP 오류, 해석 실패, 요청과 다른 세션의 자료 | 오류 |
| 호출 작업이 취소됨 | `CancellationError` |
