# 드라이버 라디오 재생 계약

[기능 목적](../README.md)과 [화면 계약](PresentationState.md)을 바탕으로 재생 객체의 공개 계약과 오디오 연동 경계를 정의합니다. 구현과 테스트의 검증 기준은 [완료기준의 재생 항목](CompletionCriteria.md#4-재생)을 따릅니다.

## 재생 객체의 책임과 공개 계약

재생 객체는 교신의 오디오 URL을 받아 준비하고 재생하며, 재생 상태와 진행 위치를 관리합니다. 자료 조회·상황 연결·교신 선택은 맡지 않습니다. ViewModel은 `RadioPlayback`만 사용하며 구체 구현과 분리합니다.

```swift
@MainActor
protocol RadioPlayback: AnyObject, Observable {
    var state: RadioPlaybackState { get }
    var position: TimeInterval? { get }
    var duration: TimeInterval? { get }

    func play(url: URL)
    func resume()
    func pause()
    func stop()
}

nonisolated enum RadioPlaybackState: Equatable, Sendable {
    case idle
    case preparing
    case playing
    case paused
    case ended
    case failed
}
```

| 상태 | 의미 |
| --- | --- |
| `idle` | 아직 재생을 요청하지 않았거나 중지·초기화됨 |
| `preparing` | 최초 오디오 준비 또는 재생 중 데이터 대기 |
| `playing` | 오디오 재생 중 |
| `paused` | 위치를 유지한 채 멈춤 |
| `ended` | 끝까지 재생함 |
| `failed` | 준비나 재생에 실패함 |

- 위치와 전체 길이는 초 단위이며, 아직 모르면 `nil`입니다.
- 실패 후 재시도와 종료 후 다시 듣기는 별도 동작을 두지 않고 `play(url:)`을 사용합니다. 둘 다 처음부터 재생하기 때문입니다.
- 앱 비활성화는 화면이 ViewModel을 거쳐 `pause()`로 전달합니다. 전화나 이어폰 연결 해제 같은 오디오 중단은 재생 객체가 직접 처리합니다.
- 재생 객체는 라디오 화면마다 전용으로 둡니다. 여러 화면이 공유하면 이전 화면의 재생 이벤트가 새 화면에 섞일 수 있습니다.
- Repository는 오디오 주소의 형식을 검증하지 않습니다. 잘못된 주소는 재생할 때 `failed`로 드러납니다.

## 오디오 연동 경계

재생 정책은 `RadioPlayback` 구현이, AVPlayer와 AVAudioSession 연결은 `RadioAudioTransport` 구현이 맡습니다. 둘을 나누면 실제 오디오 없이 이벤트의 순서를 바꿔 가며 재생 정책을 검증할 수 있습니다. 자동 재개나 늦은 이벤트의 반영 여부는 연동 경계에서 판단하지 않습니다.

```swift
@MainActor
protocol RadioAudioTransport: AnyObject {
    func prepare(url: URL, onEvent: @escaping @MainActor @Sendable (RadioAudioEvent) -> Void)

    func play()
    func pause()
    func stop()
}

nonisolated enum RadioAudioEvent: Sendable {
    case ready
    case waiting
    case playing
    case progress(position: TimeInterval?, duration: TimeInterval?)
    case ended
    case failed
    case interrupted
}
```

| 이벤트 | 의미 |
| --- | --- |
| `ready` | 최초 준비 완료 또는 데이터 대기 해소. 재생하라는 요청은 아님 |
| `waiting` | 재생할 데이터를 기다리는 중 |
| `playing` | 실제로 재생을 시작함. 재생 상태를 `playing`으로 바꾸는 근거 |
| `progress` | 그 시점의 위치와 길이. `nil`은 모른다는 뜻이며, 바뀌지 않은 값을 생략한 것이 아님 |
| `ended` | 끝까지 재생함 |
| `failed` | 준비·재생 또는 명령의 실패 |
| `interrupted` | 일시정지가 필요한 외부 중단. 오디오 세션 비활성화와 이어폰 연결 해제를 구분하지 않음 |

[AVPlayer 재생 상태](https://developer.apple.com/documentation/avfoundation/avplayer/timecontrolstatus-swift.property), [오디오 중단](https://developer.apple.com/documentation/avfaudio/handling-audio-interruptions), [출력 경로 변경](https://developer.apple.com/documentation/avfaudio/responding-to-audio-route-changes)에 관한 Apple 문서를 참고합니다.

### 작업 구분과 중단

- `prepare`에 전달한 콜백은 그 준비 작업에만 속합니다. 같은 URL을 다시 준비해도 다른 작업이므로 URL로 최신 여부를 판단하지 않습니다.
- 교체하거나 중지해도 이미 전달 중이던 이벤트는 늦게 도착할 수 있습니다. 재생 객체가 작업을 구분해 이전 작업의 이벤트를 무시합니다.
- 이벤트를 무시하는 것만으로는 소리가 멈추지 않습니다. 일시정지와 중지는 실제 플레이어에도 전달합니다.
- 일시정지와 외부 중단은 재생 의도를 해제합니다. 같은 작업의 `ready`나 `playing`이 늦게 도착해도 의도를 되살리지 않습니다.
- 이벤트는 `prepare`를 호출하는 중에도 도착할 수 있습니다. 재생 객체는 호출하기 전에 새 작업을 구분해 둡니다.
- 데이터 대기는 이미 끝난 최초 준비를 무효화하지 않습니다. 그래서 대기 중에 일시정지했다가 이어 들을 때 준비 완료를 다시 기다리지 않습니다.
- 이어폰 연결이 끊기면 스피커로 갑자기 소리가 나지 않도록 외부 중단으로 다룹니다.
