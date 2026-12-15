# 레이스 목록 작업 안내

사용자에게 제공하려는 경험과 그 이유는 [README](README.md)를 참고합니다.

## 현재 작업 범위
- 조회 시즌은 2026으로 고정합니다.
- 최초 조회와 실패 후 재시도를 다룹니다. 연도 선택, 페이지네이션, 사용자 조작에 의한 새로고침은 현재 범위에 포함하지 않습니다.
- 목록에 필요한 정보만 조회합니다. 드라이버 결과와 라디오 조회는 다음 화면의 책임입니다.
- 레이스 선택 후 상세 화면으로 이동하는 연결을 다룹니다. 상세 화면 자체의 구현은 별도 기능의 범위입니다.
- 앱은 OpenF1 API Provider를 사용하며 데모 JSON 공급은 테스트용으로 보존합니다.

## 작업별 문서
- 데이터 모델·Repository·Provider 작업: [Repository 계약](Docs/RepositoryContract.md)을 읽습니다.
- UseCase·Interactor와 목록 제공 규칙 작업: [UseCase 계약](Docs/UseCaseContract.md)을 읽습니다. 후보 모델을 바꾸는 경우 Repository 계약도 확인합니다.
- ViewModel·View 작업: [화면 상태](Docs/PresentationState.md)를 읽습니다. 조회 입출력을 바꾸는 경우 UseCase·Repository 계약도 확인합니다.
- 기능 범위를 바꾸는 작업: README의 목적, 이 문서의 작업 범위와 영향을 받는 계약을 먼저 확인합니다.
- 동작을 바꾸면 해당 계약과 [완료기준](Docs/CompletionCriteria.md)을 함께 갱신합니다.
- README, 이 파일과 Docs의 문서는 앱 타깃에서 제외합니다. 문서를 추가·이동·삭제하면 Xcode 동기화 그룹의 제외 목록도 맞춥니다.
