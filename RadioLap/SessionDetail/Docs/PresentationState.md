# 세션 상세 화면 상태

[UseCase 계약](UseCaseContract.md)을 바탕으로 ViewModel의 공개 계약과 View의 책임을 정의합니다.

## ViewModel의 공개 계약

ViewModel은 드라이버 조회와 상태 전환, 취소를 관리합니다. View는 `SessionDetailPresentation`만 사용합니다.

```swift
@MainActor
protocol SessionDetailPresentation: AnyObject, Observable {
    var session: Session { get }
    var state: SessionDetailState { get }
    func load()
    func cancel()
}
```

`session`은 목록에서 선택한 세션입니다. 대회 이름, 장소, 시즌, 종류, 시작 시각이 모두 들어 있어 다시 조회하지 않습니다.

`SessionDetailViewModel`은 이 계약과 `SessionDetailUseCase`를 함께 구현합니다. 정렬은 UseCase 계약의 메서드에서 끝내고, 상태를 만들 때 다시 정렬하지 않습니다.

## 상태

```swift
enum SessionDetailState: Equatable {
    case idle
    case loading
    case content([SessionDriverGroup])
    case empty
    case failed(message: String)
}

struct SessionDriverGroup: Equatable {
    let kind: Kind
    let drivers: [SessionDriver]

    enum Kind: CaseIterable {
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
| `content` | 드라이버가 한 명 이상 있음 |
| `empty` | 정상 조회했으나 드라이버가 없음 |
| `failed` | 조회 실패와 사용자 안내 메시지 |

상태는 드라이버 영역만 표현합니다. 세션의 기본 정보는 조회 상태와 관계없이 표시합니다. 빈 배열은 `content([])`가 아닌 `empty`로 표현합니다.

## 드라이버 그룹

정렬된 드라이버를 순서를 유지한 채 나눕니다. 그룹은 `Kind`를 선언한 순서로 놓고, 드라이버가 없는 그룹은 만들지 않습니다.

| 그룹 | 의미 |
| --- | --- |
| `ranked` | 결과와 순위가 있음 |
| `unranked` | 결과는 있으나 순위가 없음 |
| `resultsUnavailable` | 결과가 없음 |

`resultsUnavailable`은 현재 자료에 결과가 없다는 뜻입니다. 나중에 제공된다고 보장하거나 없는 이유를 단정하지 않습니다.

## 조회와 취소

- `load()`는 최초 조회와 재시도에 함께 씁니다. 이전 요청을 취소하고 바로 `loading`으로 바꾼 뒤 새로 조회합니다.
- `cancel()`은 진행 중인 요청을 취소하고 바로 `idle`로 바꿉니다. 진행 중인 요청이 없으면 상태를 유지합니다.
- 취소되거나 새 요청으로 대체된 요청의 결과는 늦게 도착해도 반영하지 않습니다.
- 요청이 `CancellationError`로 끝나면 실패가 아니라 `idle`로 표현합니다.

## View의 책임

View는 상태를 표시하고 조회 시점과 화면 이동을 정합니다.

### 조회 시점

- 화면이 나타날 때 `idle`이면 조회합니다. 라디오에서 돌아와도 이미 받은 결과는 다시 조회하지 않습니다.
- 화면이 사라지면 진행 중인 조회를 취소합니다.

### 표시

| 대상 | 내용 |
| --- | --- |
| 세션 | 시즌, 종류, 대회 이름, 시작 날짜, 장소 |
| 목록 제목 | 순위의 기준과 전체 인원수 |
| 드라이버 | 순위, 약칭, 이름, 팀 이름, 경기 상태 |

- 세션 종류의 이름은 [대회 목록](../../MeetingList/Docs/PresentationState.md#표시)과 같습니다.
- 날짜는 기기 시간대로 표시합니다. 시즌은 날짜에서 계산하지 않고 `Session.season`을 씁니다.
- 라디오의 개수는 조회하지 않으므로 표시하지 않습니다.

### 순위의 기준

같은 순위라도 세션의 종류에 따라 뜻이 다르므로 무엇의 순서인지 함께 알립니다.

| 세션 | 기준 |
| --- | --- |
| 레이스, 스프린트 | 도착 순서 |
| 연습 1~3, 예선, 스프린트 예선 | 랩 타임 순서 |

### 경기 상태

`DNF`, `DNS`, `DSQ`는 세션의 종류와 관계없이 같은 문구로 표시합니다. 예선에서 다음 구간에 올라갔지만 끝까지 치르지 못한 드라이버도 순위와 함께 `DNF`가 됩니다. 순위가 있다고 상태를 숨기지 않습니다.

### 이동

드라이버를 누르면 `session`과 그 `SessionDriver`를 라디오 화면에 전달합니다. 결과나 순위가 없는 드라이버도 선택할 수 있습니다. 선택한 드라이버는 View가 갖습니다.
