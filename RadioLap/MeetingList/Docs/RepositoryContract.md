# 대회 목록 Repository 계약

시즌의 대회와 세션을 제공하는 계약입니다. 목록에 보여 줄 세션의 선별과 정렬은 [UseCase 계약](UseCaseContract.md)을 따릅니다.

## 책임과 입출력

Repository는 대회와 세션 자료를 요청하고, 응답을 해석·연결하여 도메인 모델로 변환합니다. 모델로 만들 수 없는 자료만 제외하며, 목록에 보여 줄지는 판단하지 않습니다. 그래서 취소된 세션과 끝나지 않은 세션도 제공하고, 현재 시각을 읽지 않습니다.

```swift
nonisolated protocol MeetingListRepository: Sendable {
    func fetchMeetings(year: Int) async throws -> [Meeting]
}
```

| 항목 | 의미 |
| --- | --- |
| `year` | 자료를 요청할 시즌입니다. |
| `[Meeting]` | 세션이 연결된 대회 목록입니다. 대회와 세션의 순서는 보장하지 않습니다. |
| 빈 배열 | 조회는 성공했으나 제공할 대회가 없는 경우입니다. |

## 데이터 요청과 연결

시즌의 대회와 모든 세션을 한 번씩 요청하고 `meeting_key`로 연결합니다. 대회마다 추가로 요청하지 않습니다.

```http
GET https://api.openf1.org/v1/meetings?year=2026
GET https://api.openf1.org/v1/sessions?year=2026
```

요청·해석·연결은 호출자의 액터를 벗어나 실행합니다. 요청 조립과 전송은 [네트워킹](../../../docs/NETWORKING.md)을 따르며, 요청이 실패해도 데모 자료로 대체하지 않습니다.

## 모델의 의미

```swift
nonisolated struct Meeting: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let location: String
    let startsAt: Date
    let endsAt: Date
    let sessions: [Session]
}

nonisolated struct Session: Identifiable, Hashable, Sendable {
    let id: Int
    let kind: SessionKind
    let meetingName: String
    let location: String
    let season: Int
    let isCancelled: Bool
    let startsAt: Date
    let endsAt: Date
}

nonisolated enum SessionKind: Hashable, Sendable {
    case practice1, practice2, practice3
    case sprintQualifying, sprint, qualifying, race
}
```

| 속성 | 의미 |
| --- | --- |
| `Meeting.id`, `Session.id` | OpenF1의 `meeting_key`와 `session_key`입니다. |
| `Meeting.name`, `Session.meetingName` | 대회 이름입니다. 두 값은 같은 대회 자료에서 가져옵니다. |
| `Meeting.location`, `Session.location` | 대회의 장소입니다. 두 값은 같은 대회 자료에서 가져옵니다. |
| `season`, `isCancelled` | 세션 자료의 시즌과 취소 여부입니다. 대회의 값으로 보충하지 않습니다. |
| `Meeting.startsAt`, `Meeting.endsAt` | 대회 자료의 시작·종료 절대 시각입니다. 세션의 시각으로 계산하지 않습니다. |
| `Session.startsAt`, `Session.endsAt` | 세션의 시작·종료 절대 시각입니다. |

## 변환할 수 없는 자료

다음 자료는 모델로 만들 수 없어 제외합니다.

| 제외 대상 | 조건 |
| --- | --- |
| 대회 | 식별자·시작 시각·종료 시각 중 하나라도 없음 |
| 대회 | 이름이나 장소가 없거나 공백뿐임 |
| 세션 | 식별자·종류·시즌·취소 여부·시작 시각·종료 시각 중 하나라도 없음 |
| 세션 | `SessionKind`에 없는 종류임. 시즌 전 테스트의 `Day 1`~`Day 3`이 해당함 |
| 세션 | 연결할 대회가 없거나 그 대회가 제외됨 |

없는 값을 기본값으로 채우지 않으며, 하나의 제외가 다른 대회나 세션에 영향을 주지 않습니다. 연결된 세션이 없는 대회는 빈 `sessions`로 제공합니다.

## 전체 실패와 취소

값이 없는 것과 해석하지 못한 것을 구분합니다. 필수 값이 누락·null이면 해당 대회나 세션만 제외하고, 값이 있는데 타입이나 날짜 형식이 맞지 않으면 하나뿐이라도 조회 전체가 실패합니다. 응답 형식이 바뀐 것을 빈 목록으로 숨기지 않기 위해서입니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 제공할 대회가 없음 | 빈 배열 |
| 통신·HTTP 오류, 해석 실패 | 오류 |
| 호출 작업이 취소됨 | `CancellationError` |
