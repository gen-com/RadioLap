# RadioLap 아키텍처

## 목적과 적용 범위
RadioLap의 책임 분리·의존 방향·의존성 조립과 계층 추가에 적용하는 공통 규칙입니다. 기능별 세부 조건은 해당 계약을 따릅니다.

## 책임과 의존 방향

### 책임을 나누는 기준
책임은 변경되는 이유를 기준으로 나눕니다. 데이터 공급 방식, 화면 표현, 앱의 핵심 개념은 서로 다른 이유와 주기로 변경되므로 각 영역을 분리하고 경계에서 교체할 수 있게 합니다.

Domain은 앱이 다루는 핵심 개념과 규칙을 담으며, 데이터 공급 방식이나 화면에 비해 상대적으로 오래 유지됩니다.

Data와 Presentation이 Domain에 의존하게 하여, 공급 방식과 화면의 변경이 핵심 개념과 계약에 미치는 영향을 줄입니다.

| 영역 | 변경되는 이유 |
| --- | --- |
| Domain | 앱의 핵심 개념과 업무 규칙이 바뀜 |
| Data | 데이터 출처나 조회·응답 처리 방식이 바뀜 |
| Presentation | 표현할 상태나 화면의 표현·상호작용이 바뀜 |

계층이나 타입은 독립적인 책임이 있을 때 추가합니다. Repository 호출을 그대로 전달하기만 하는 Interactor처럼 구조를 맞추기 위한 코드는 작성하지 않습니다.

### 무엇을 표현할지와 어떻게 표현할지
Presentation에서는 무엇을 표현할지와 어떻게 표현할지를 나눕니다.

ViewModel은 조회 결과를 바탕으로 로딩·내용·빈 결과·실패 등 표현할 상태를 결정하고, 요청의 유효성을 관리합니다. 무엇을 어떤 순서로 제공할지는 UseCase가 보장하며 ViewModel은 그 결과를 유지합니다. View는 그 상태를 받아 배치·날짜 형식·로딩 표시 등 화면으로 표현하는 방식을 담당합니다.

예를 들어 로딩 표시를 스피너에서 다른 형태로 바꾸더라도 ViewModel의 로딩 상태는 유지할 수 있습니다. 반면 재조회 중 기존 목록을 유지하도록 동작을 바꾼다면 표현할 상태가 달라지므로 ViewModel의 상태 계약을 검토합니다.

### 책임 구분

| 영역 | 책임 | 맡지 않는 책임 |
| --- | --- | --- |
| Domain | 모델의 의미, Repository·UseCase의 입출력·보장 조건, 화면과 독립적인 업무 규칙 정의와 수행 | 외부 응답 형식 해석, 화면 상태 |
| Data | 파일·API에서 자료 조회, 응답 해석·연결·형식 변환, 계약에 맞는 Domain 모델 반환 | UseCase가 맡는 선별·정제·정렬, 화면 상태 |
| Presentation / ViewModel | 조회 요청·재시도·취소, 요청 결과의 유효성 판단과 화면 상태 관리 | 파일·API 직접 접근, 외부 응답 해석, 다른 구현이 맡은 UseCase 규칙 재수행 |
| Presentation / View | 상태 표시, 날짜 표현, 사용자 이벤트 전달, 화면 생명주기에 따른 ViewModel 호출 | 외부 자료 조회·변환, 조회 결과의 유효성 판단 |
| Dependency / 의존성 계약 | 기능이 부모에게서 받아야 하는 외부 의존성 선언 | 기능 내부 구현의 조립, 화면 진입 입력과 화면 동작 |
| Dependency / Component | 자기 기능의 구체 구현 생성·의존성 조립, 조립한 ViewModel과 다음 기능의 Component 제공 | 다른 기능의 내부 조립, 화면 상태 소유 |

기능은 같은 계약 구조를 가집니다. Repository는 외부 자료를 해석·연결한 후보를 제공하고, UseCase는 기능의 규칙으로 후보를 정리하며, Presentation은 View가 사용하는 상태·동작 계약입니다. 각각 Provider·Interactor·ViewModel이 구현합니다. 예를 들어 레이스 목록의 UseCase는 종료된 결승을 선별해 최신순으로 정렬합니다.

계약을 나누는 것과 구현체를 나누는 것은 별개입니다. UseCase의 규칙이 단순하면 Interactor를 따로 두지 않고 ViewModel이 UseCase 계약까지 구현할 수 있습니다. 이때도 규칙은 UseCase 계약의 메서드에 두어 화면 상태 관리와 구분합니다. 여러 화면이 같은 규칙을 쓰거나 규칙이 복잡해지면 Interactor로 나눕니다.

### 코드 의존 방향
화살표는 타입·계약을 참조하는 방향입니다. 실행 순서나 데이터 전달 방향을 뜻하지 않습니다.

```mermaid
flowchart LR
    View["View"] --> Presentation["Presentation 계약"]
    ViewModel["ViewModel"] -.->|구현| Presentation
    ViewModel --> UseCase["UseCase 계약"]
    ViewModel -.->|규칙이 단순하면 직접 구현| UseCase
    Interactor["Interactor"] -.->|구현| UseCase
    Interactor --> Repository["Repository 계약"]
    Provider["Provider"] -.->|구현| Repository
```

ViewModel이 UseCase 계약을 직접 구현하면 Interactor 대신 Repository 계약을 참조합니다.

Domain은 Data·Presentation·조립 타입을 참조하지 않고, Data는 Presentation을 참조하지 않습니다. 폴더를 나누는 것만으로 의존 방향이 강제되지는 않으므로 타입을 추가하거나 변경할 때 참조 관계도 확인합니다.

### 구현체 교체와 계약
데이터 공급 방식을 교체하더라도 소비자가 기대하는 동작의 의미는 유지해야 합니다. 테스트용 구현과 라이브 구현은 같은 Repository 계약을 따르며, 조회 조건·반환값·빈 결과·실패·취소·순서 보장의 의미를 일관되게 제공합니다.

프로토콜의 메서드 형태가 같아도 한 구현은 실패를 오류로 전달하고 다른 구현은 빈 결과로 바꾼다면 같은 동작으로 교체할 수 없습니다. 구현체를 추가하거나 교체할 때는 기능별 Repository 계약과 완료기준을 기준으로 확인합니다.

OpenF1 Provider와 Demo Provider는 서로를 호출하지 않으며, API 실패를 데모 데이터로 대체하지 않습니다.

## 의존성 조립 규칙
조립을 분리하지 않으면 View나 ViewModel이 자신이 사용할 Provider·Interactor를 직접 생성하게 됩니다. 그러면 화면 표현과 상태 관리라는 책임에 "어떤 구현을 연결할지"라는 다른 관심사가 섞이고, 구현을 교체하거나 테스트 대역을 넣을 때마다 View나 ViewModel을 고쳐야 합니다.

그래서 구현의 선택과 연결은 기능별 Component에 모읍니다.

### Component
- 자기 기능(Provider·Interactor)과 화면에 필요한 객체를 조립해 ViewModel로 제공합니다. ViewModel에는 Component 내의 필요한 계약을 주입합니다.
- 다음 기능으로 이어지는 연결은 Component 단위로 합니다. 앱 Component는 첫 기능의 Component를, 기능 Component는 다음 기능의 Component를 만들어 제공합니다.
- 앱 수명 동안 공유하는 객체(현재 OpenF1Client)는 AppComponent가 소유하고 Dependency로 전달합니다. 그 밖의 객체는 보관하지 않고 조립할 때 새로 만듭니다.

### Dependency
- 기능이 부모에게서 받아야 하는 외부 의존성의 계약입니다. 자식 기능이 필요한 것만 선언하고 부모 Component가 구현합니다.
- 받을 외부 의존성이 없으면 두지 않습니다.

### 화면과 상태 소유
- 다음 화면은 이동을 시작하는 View가 직접 만들면서 그 화면의 Component를 넘겨줍니다. 넘겨받은 View는 Component에서 ViewModel을 받아 SwiftUI 상태로 소유합니다.
- 화면 이동용 선택과 이동 상태는 View가 소유합니다.

다음은 합의한 **기능별 조립과 진입 연결 방향**입니다. 화살표는 기능 진입에 필요한 Component 제공과 내부 의존성 조립 책임을 나타내며, 객체 생성 시점이나 소유 수명을 뜻하지 않습니다.

```mermaid
flowchart TD
    App["AppComponent"] -->|목록 Component 제공| List["RaceListComponent"]
    List -->|상세 Component 제공| Detail["RaceDetailComponent"]
    List -->|목록 내부 조립| ListDependencies["목록 Provider · Interactor"]
    Detail -->|상세 내부 조립| DetailDependencies["상세 Provider · Interactor"]
    Detail -->|라디오 Component 제공| Radio["DriverRadioComponent"]
    Radio -->|라디오 내부 조립| RadioDependencies["조회 의존성 · 화면별 재생 객체 생성"]
```

## 관련 문서
공통 아키텍처 규칙은 이 문서에 유지합니다. 기능별 문맥·계약·완료기준은 각 기능의 문서에서, 작업 범위와 승인 절차는 AGENTS.md에서 확인합니다.

- [목록 작업 안내](../RadioLap/RaceList/AGENTS.md): 목록 작업 범위·Repository·UseCase 계약·화면 상태·완료기준의 진입점
- [상세 작업 안내](../RadioLap/RaceDetail/AGENTS.md): 상세 목적·Repository·UseCase·화면 계약·완료기준의 진입점
- [라디오 작업 안내](../RadioLap/DriverRadio/AGENTS.md): 라디오 목적·Repository·UseCase·화면·재생 계약·완료기준의 진입점
- [코드 작성 규칙](CODING_CONVENTIONS.md): 함수 구성과 명명, SwiftUI 화면 구성
- [문서화 규칙](DOCUMENTATION.md): Swift 파일 헤더와 Domain 모델·계약 프로토콜의 문서 주석
- [네트워킹](NETWORKING.md): OpenF1 공통 클라이언트의 요청 조립·전송과 오류·취소 전달
- [테스트 작성 원칙](TESTING.md): 계약 기반 검증과 테스트 구성
