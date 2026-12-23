# 대회 목록 화면 상태

[UseCase 계약](UseCaseContract.md)을 바탕으로 ViewModel의 공개 계약과 View의 책임을 정의합니다.

## ViewModel의 공개 계약

ViewModel은 목록 조회와 상태 전환, 취소를 관리합니다. View는 `MeetingListPresentation`만 사용합니다.

```swift
@MainActor
protocol MeetingListPresentation: AnyObject, Observable {
    var season: Int { get }
    var state: MeetingListState { get }
    func load()
    func cancel()
}
```

`season`은 2026으로 고정합니다.

## 상태

```swift
enum MeetingListState: Equatable {
    case idle
    case loading
    case content([Meeting])
    case empty
    case failed(message: String)
}
```

| 상태 | 의미 |
| --- | --- |
| `idle` | 최초 조회 전 또는 조회 취소 후 |
| `loading` | 유효한 조회 진행 중 |
| `content` | UseCase가 제공한 순서의 대회가 하나 이상 있음 |
| `empty` | 정상 조회했으나 보여 줄 대회가 없음 |
| `failed` | 조회 실패와 사용자 안내 메시지 |

빈 배열은 `content([])`가 아닌 `empty`로 표현합니다.

## 조회와 취소

- `load()`는 최초 조회와 재시도에 함께 씁니다. 이전 요청을 취소하고 바로 `loading`으로 바꾼 뒤 새로 조회합니다.
- 종료 판단 기준 시각은 `load()`를 호출할 때마다 한 번 읽어 UseCase에 전달합니다.
- `cancel()`은 진행 중인 요청을 취소하고 바로 `idle`로 바꿉니다. 진행 중인 요청이 없으면 상태를 유지합니다.
- 취소되거나 새 요청으로 대체된 요청의 결과는 늦게 도착해도 반영하지 않습니다.
- 요청이 `CancellationError`로 끝나면 실패가 아니라 `idle`로 표현합니다.

## View의 책임

View는 상태를 표시하고 조회 시점, 펼침, 화면 이동을 정합니다.

### 조회 시점

- 화면이 나타날 때 `idle`이면 조회합니다. 상세에서 돌아와도 이미 받은 목록은 다시 조회하지 않습니다.
- 화면이 사라지면 진행 중인 조회를 취소합니다.

### 펼침

- 처음에는 모든 대회가 접혀 있습니다.
- 대회를 누르면 세션이 펼쳐지고, 다시 누르면 접힙니다.
- 여러 대회를 동시에 펼칠 수 있습니다. 한 대회를 펼쳐도 다른 대회는 그대로입니다.
- 상세에서 돌아와도 펼친 상태를 유지합니다. 앱을 다시 실행하면 모두 접힙니다.
- 펼친 대회의 식별자는 View가 갖고, 조회 상태에 포함하지 않습니다.

### 표시

| 대상 | 내용 |
| --- | --- |
| 대회 | 이름, 장소, 기간, 펼침 여부 |
| 세션 | 종류, 시작 날짜와 시각 |

- 대회의 기간은 `Meeting`의 `startsAt`과 `endsAt`으로 표시합니다. 진행 중인 주말에도 끝난 세션까지가 아니라 주말 전체를 표시합니다.
- 세션 종류는 연습 1, 연습 2, 연습 3, 스프린트 예선, 스프린트, 예선, 레이스로 표시합니다.
- 날짜와 시각은 기기 시간대로 표시하며, 순서를 바꾸지 않습니다.
- VoiceOver는 대회의 펼침 여부를 함께 읽습니다.

### 이동

세션을 누르면 그 `Session`을 상세 화면에 전달합니다. 선택한 세션은 View가 갖습니다.
