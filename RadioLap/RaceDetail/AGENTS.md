# 레이스 상세 작업 안내

사용자에게 제공하려는 경험과 그 이유는 [README](README.md)를 참고합니다.

## 현재 작업 범위
- 목록에서 선택한 Race를 받아 기본 정보로 사용합니다. 세션·대회를 다시 조회하지 않고 참가자·결과만 조회합니다.
- 드라이버 선택 후 라디오 화면으로 이동하는 연결을 다룹니다. 라디오 조회·재생·대사 생성은 별도 기능의 범위입니다.
- 공개 라디오 개수 표시는 보류합니다.
- 사진·팀 색상·랩·타이어·주행 중 순위는 현재 범위에 포함하지 않습니다.
- Race 파일 이동과 공통 모델 계층 신설은 현재 범위에 포함하지 않습니다.
- 앱은 OpenF1 API Provider를 사용하며 데모 JSON 공급은 테스트용으로 보존합니다.

## 작업별 문서
- 데이터 모델·Repository·Provider 작업: [Repository 계약](Docs/RepositoryContract.md)을 읽습니다.
- UseCase·Interactor와 참가자 정규화·중복 처리 작업: [UseCase 계약](Docs/UseCaseContract.md)을 읽습니다. 후보 모델을 바꾸는 경우 Repository 계약도 확인합니다.
- ViewModel·View 작업: [화면 상태와 동작](Docs/PresentationState.md)을 읽습니다. 조회 입출력을 바꾸는 경우 UseCase·Repository 계약도 확인합니다.
- 기능 범위를 바꾸는 작업: README의 목적, 이 문서의 작업 범위와 영향을 받는 계약을 먼저 확인합니다.
- 동작을 바꾸면 해당 계약과 [완료기준](Docs/CompletionCriteria.md)을 함께 갱신합니다.
- 테스트용 JSON은 수정 없이 사용할 입력으로 구성하고, 재사용할 수 있는 자료는 합쳐 파일명으로 구분합니다.
- README, 이 파일과 Docs의 문서는 앱 타깃에서 제외합니다. 문서를 추가·이동·삭제하면 Xcode 동기화 그룹의 제외 목록도 맞춥니다.
