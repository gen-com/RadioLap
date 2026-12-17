# 드라이버 라디오 작업 안내

사용자에게 제공하려는 경험과 그 이유는 [README](README.md)를 참고합니다.

## 현재 작업 범위
- 상세에서 선택한 Race와 RaceDriver를 받아 기본 정보로 사용합니다. 기본 정보를 다시 조회하지 않고 라디오·랩·순위·스틴트만 조회합니다.
- 응답의 오디오 URL을 이용한 재생·일시정지와 진행 표시를 다룹니다. 구간 탐색, 배속, 자동 연속 재생, 백그라운드 재생은 현재 범위에 포함하지 않습니다.
- 대사 생성은 현재 범위에 포함하지 않습니다.
- Race·RaceDriver를 복제한 별도 진입 모델과 공통 모델 계층 신설은 현재 범위에 포함하지 않습니다.
- 앱은 OpenF1 API Provider를 사용하며 데모 JSON 공급은 테스트용으로 보존합니다.

## 작업별 문서
- 데이터 모델·Repository·Provider 작업: [Repository 계약](Docs/RepositoryContract.md)을 읽습니다.
- UseCase·Interactor와 자료 정리·상황 연결 작업: [UseCase 계약](Docs/UseCaseContract.md)을 읽습니다. 자료 모델을 바꾸는 경우 Repository 계약도 확인합니다.
- ViewModel·View 작업: [화면 상태와 동작](Docs/PresentationState.md)을 읽습니다. 조회 입출력을 바꾸는 경우 UseCase·Repository 계약도, 재생 제어를 바꾸는 경우 재생 계약도 확인합니다.
- 재생 객체와 오디오 연동 작업: [재생 계약](Docs/PlaybackContract.md)을 읽습니다.
- 기능 범위를 바꾸는 작업: README의 목적, 이 문서의 작업 범위와 영향을 받는 계약을 먼저 확인합니다.
- 동작을 바꾸면 해당 계약과 [완료기준](Docs/CompletionCriteria.md)을 함께 갱신합니다.
- 테스트용 JSON은 수정 없이 사용할 입력으로 구성하고, 재사용할 수 있는 자료는 합쳐 파일명으로 구분합니다.
- README, 이 파일과 Docs의 문서는 앱 타깃에서 제외합니다. 문서를 추가·이동·삭제하면 Xcode 동기화 그룹의 제외 목록도 맞춥니다.
