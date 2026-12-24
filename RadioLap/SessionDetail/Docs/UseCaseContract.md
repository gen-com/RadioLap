# 세션 상세 UseCase 계약

상세에 보여 줄 드라이버의 순서를 정의합니다. 자료의 조회와 해석, 모델의 의미는 [Repository 계약](RepositoryContract.md)을 따릅니다.

## 책임과 입출력

`SessionDetailUseCase`는 Repository가 제공한 드라이버를 결과에 따라 정렬해 제공합니다. 규칙이 정렬뿐이라 별도의 Interactor를 두지 않고 `SessionDetailViewModel`이 구현합니다.

```swift
nonisolated protocol SessionDetailUseCase: Sendable {
    func fetchDrivers(sessionID: Int) async throws -> [SessionDriver]
}
```

| 항목 | 의미 |
| --- | --- |
| `sessionID` | 조회할 세션입니다. Repository에 그대로 전달합니다. |
| `[SessionDriver]` | 정렬을 마친 드라이버 목록입니다. |
| 빈 배열 | 드라이버가 없는 정상 결과입니다. |

대회 이름과 장소 같은 기본 정보는 호출자가 가진 `Session`에 있으므로 받거나 돌려주지 않습니다.

## 정렬

다음 순서로 놓습니다.

| 순서 | 대상 | 같은 대상 안의 순서 |
| --- | --- | --- |
| 1 | 순위가 있는 드라이버 | 순위 오름차순, 순위가 같으면 번호 오름차순 |
| 2 | 결과는 있지만 순위가 없는 드라이버 | 번호 오름차순 |
| 3 | 결과가 없는 드라이버 | 번호 오름차순 |

- 순서는 결과와 순위의 유무, 순위의 값으로만 정합니다. 미완주·미출발·실격은 순서에 영향을 주지 않습니다.
- 드라이버를 제외하거나 순위를 새로 매기지 않습니다.
- Repository가 제공한 순서는 결과에 영향을 주지 않습니다. 호출자는 결과를 다시 정렬하지 않고 그대로 사용할 수 있습니다.

정렬은 호출자의 액터에서 실행합니다. 드라이버가 20명 남짓이라 다른 액터로 넘기지 않습니다.

## 실패와 취소

빈 결과, 조회 실패, 취소를 서로 바꾸지 않습니다.

| 상황 | 호출자가 받는 것 |
| --- | --- |
| 드라이버가 없음 | 빈 배열 |
| Repository의 조회가 실패함 | Repository가 던진 오류 |
| 호출 작업이 취소됨 | `CancellationError` |
