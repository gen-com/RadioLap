# 네트워킹

OpenF1 API에 요청을 보내는 공통 클라이언트의 규칙입니다. 클라이언트의 소유와 전달은 [아키텍처](ARCHITECTURE.md), 기능별 요청 경로와 응답 해석은 각 기능의 Repository 계약을 따릅니다.

## 요청

요청은 `OpenF1Request`의 경로·HTTP 메서드·헤더와 기능별 Encodable Query·본문으로 표현합니다. `OpenF1Client`는 URLComponents의 scheme·host·path·queryItems를 조립한 뒤 URLRequest를 생성합니다.

| 항목 | 규칙 |
| --- | --- |
| 쿼리 | CodingKeys를 보존하며 문자열·정수를 지원합니다. nil은 생략합니다. 배열·중첩 객체·Boolean·소수는 지원하지 않습니다. |
| 본문 | Encodable 본문을 JSON으로 인코딩하고 Content-Type을 설정합니다. 현재 OpenF1 조회는 본문 없는 GET입니다. |
| 조립 오류 | 전송 전에 오류로 전달합니다. |

## 전송과 응답

- URLSession 기반으로 HTTPS 요청을 보냅니다. 요청 대기 제한은 30초, 전체 리소스 제한은 60초입니다.
- OpenF1의 무료 사용 제한(초당 3개, 분당 30개) 가운데 초당 제한을 넘지 않도록, 1.1초 동안 세 개까지만 보냅니다. 넘는 요청은 실패시키지 않고 차례가 될 때까지 기다렸다가 보냅니다.
- 기다리는 중에 취소되면 보내지 않고 `CancellationError`를 전달합니다. 기다린 시간은 요청 대기 제한에 넣지 않습니다.
- 분당 제한은 조절하지 않습니다. 넘으면 429를 다른 HTTP 오류와 같이 전달합니다.
- HTTP 2xx를 확인합니다.
- 자동 재시도와 응답 캐시를 사용하지 않습니다. 실패 후 재시도는 각 화면의 동작을 따릅니다.
- 통신 실패·시간 초과·HTTP 오류는 빈 결과로 바꾸지 않고 전달합니다.
- 전송 계층의 취소는 `CancellationError`로 통일합니다.
