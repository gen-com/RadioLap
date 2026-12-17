# 드라이버 라디오 화면 상태와 동작

[기능 목적](../README.md), [현재 작업 범위](../AGENTS.md#현재-작업-범위), [UseCase 계약](UseCaseContract.md)과 [재생 계약](PlaybackContract.md)을 바탕으로 ViewModel의 공개 계약과 View의 책임을 정의합니다. 구현과 테스트의 검증 기준은 [완료기준](CompletionCriteria.md)을 따릅니다.

## ViewModel의 책임과 공개 계약

ViewModel은 상세에서 선택한 Race와 RaceDriver로 라디오·랩·순위·스틴트 조회를 요청하고, 자료별 조회 상태와 요청 결과의 유효성, 교신 선택과 그에 따른 재생 제어를 관리합니다. View가 사용하는 상태와 동작은 `DriverRadioPresentation`으로 정의하며 구체 구현과 분리합니다.

```swift
@MainActor
protocol DriverRadioPresentation: AnyObject, Observable {
    var race: Race { get }
    var driver: RaceDriver { get }
    var radioState: RadioLoadState<[RadioRecord]> { get }
    var lapsState: RadioLoadState<[DriverLap]> { get }
    var positionsState: RadioLoadState<[DriverPosition]> { get }
    var stintsState: RadioLoadState<[DriverStint]> { get }
    var selectedRadioID: RadioRecordID? { get }
    var playbackState: RadioPlaybackState { get }
    var playbackPosition: TimeInterval? { get }
    var playbackDuration: TimeInterval? { get }

    func load()
    func retry(_ data: RadioDataKind)
    func selectRadio(_ id: RadioRecordID)
    func play()
    func pause()
    func leave()
    func context(for id: RadioRecordID) -> RadioContext?
}
```

- 교신 선택은 재생 중지와 상황 표시를 함께 바꾸므로 ViewModel이 관리합니다. View가 소유하는 화면 이동용 선택과 구분합니다.
- 재생 상태의 원본은 재생 객체가 관리합니다. ViewModel은 그 값을 전달만 하고 따로 보관하지 않습니다.

## 상태

```swift
nonisolated enum RadioLoadState<Value: Equatable & Sendable>: Equatable, Sendable {
    case idle
    case loading
    case loaded(Value)
    case failed(message: String)
}

nonisolated enum RadioDataKind: Sendable {
    case radio
    case laps
    case positions
    case stints
}
```

| 상태 | 의미 |
| --- | --- |
| `idle` | 최초 조회 전 또는 조회 취소 후 |
| `loading` | 유효한 조회 진행 중 |
| `loaded` | 조회 성공. 빈 배열은 정상 빈 결과 |
| `failed` | 조회 실패와 사용자 안내 메시지 |

네 자료는 같은 상태 타입을 쓰되 각각 독립적으로 관리합니다. 하나의 화면 상태로 묶지 않으므로, 상황 자료가 늦거나 실패해도 교신을 고르고 들을 수 있습니다.

## 공개 동작

| 동작 | 의미 |
| --- | --- |
| `load()` | 아직 조회하지 않은 자료의 조회를 시작 |
| `retry(_:)` | 실패한 자료 하나를 다시 요청 |
| `selectRadio(_:)` | 교신을 펼치거나 접음 |
| `play()`, `pause()` | 펼친 교신을 재생하거나 일시정지 |
| `leave()` | 화면 이탈. 조회를 취소하고 선택과 재생을 초기화 |
| `context(for:)` | 교신의 상황 연결 결과를 계산 |

동작별 조건과 결과는 [완료기준의 ViewModel 항목](CompletionCriteria.md#3-viewmodel)과 [재생 항목](CompletionCriteria.md#4-재생)을 따릅니다.

앱이 비활성화되면 `leave()`가 아니라 `pause()`를 씁니다. 같은 화면으로 돌아와 이어 들을 수 있어야 하고, 앱이 다시 활성화될 때는 `load()`를 부르지 않아 취소한 조회가 다시 시작되지 않기 때문입니다.

## 조회와 취소

취소는 UseCase와 하위 Repository 작업의 즉시 종료를 보장하지 않습니다. 그래서 ViewModel은 요청의 종료를 기다리지 않고 상태를 전환하며, 취소되거나 대체된 요청의 결과는 반영하지 않습니다.

요청의 유효성은 자료 종류마다 따로 판단합니다. 한 자료의 실패나 재시도가 다른 자료의 조회에 영향을 주지 않습니다.

## 상황 연결 결과

`context(for:)`는 교신의 기록 시각과 현재까지 조회에 성공한 자료를 UseCase의 `resolveContext`에 전달해 계산합니다. 반환 조건은 [완료기준의 상황 연결 결과 항목](CompletionCriteria.md#상황-연결-결과)을, 결과의 의미는 [UseCase 계약의 연결 결과](UseCaseContract.md#연결-결과)를 따릅니다.

- 결과를 저장하지 않고 읽을 때마다 계산합니다. 상황 자료가 늦게 도착하거나 재시도에 성공해도 따로 갱신할 값이 없습니다.
- 접힌 교신의 랩도 이 결과로 표시합니다. View가 원본 자료에서 상황을 계산하지 않습니다.

## View의 책임

View는 상태를 표시하고 화면의 진입·이탈과 앱 비활성화를 ViewModel에 알립니다. 표시와 호출 시점의 기준은 [완료기준의 화면 항목](CompletionCriteria.md#5-화면)을 따릅니다.

- 상황의 연결 근거는 `RadioContext`로 확인할 수 있는 만큼만 보여줍니다. 표시를 위해 `RadioContext`를 확장하지 않습니다.
- ViewModel은 화면이 처음 나타날 때 Component에서 한 번 받아 유지합니다. 화면이 다시 그려질 때마다 받으면 재생 객체도 새로 생겨 듣던 교신이 끊깁니다.
- 기록 시각은 기기 시간대를 적용해 표시만 합니다. 원본 절대 시각과 상황 연결은 바꾸지 않습니다.
