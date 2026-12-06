# 잠만보 | Jammanbo

잠만보는 Apple 건강의 수면 기록에 생활습관과 일정을 더해, **어떻게 잤는지 돌아보고 오늘 몇 시에 잘지 계획하는** SwiftUI 앱입니다. iPhone에서 수면 조회·체크인·질문·계획·PDF 공유를 사용할 수 있습니다. Apple Watch 동반 앱은 손목에서 입력한 체크인을 iPhone에 전달합니다.

[iPhone 화면 캡처와 기능 안내](images/README.md)

## 주요 기능

| 화면 | 할 수 있는 일 |
| --- | --- |
| **오늘** | Apple 건강에서 최근 7일의 수면 시간을 읽고, 기상일 기준으로 합산합니다. 수면 단계와 일별 상세, 실제 기록·샘플 출처를 표시합니다. |
| **체크인** | 기분, 스트레스, 카페인, 전날 운동·음주를 기록합니다. 운동과 음주는 **있음·없음·미기록**을 구분합니다. 최근 30건을 기기에 저장하며 기록을 수정하거나 삭제할 수 있습니다. |
| **질문** | 평균 수면과 수면 단계를 확인하고, 운동·음주·카페인·스트레스 여부에 따라 수면 시간 차이를 비교합니다. 날짜, 비교한 기록 수, 양쪽 평균을 함께 보여줍니다. **질문 이력**에는 당시 질문·답변·근거를 최대 50건 보관하며 다시 열거나 삭제할 수 있습니다. |
| **계획** | 기상 날짜·시각과 목표 수면 시간(6~10시간)을 지정합니다. 직접 입력한 일정이나 iPhone 캘린더 일정이 수면에 영향을 주면, 일정 종료 후 준비 시간 30분을 반영해 취침 시각·부족한 수면 시간·대안 기상 시각을 제안합니다. |
| **요약** | 최근 7일 중 날짜와 포함할 항목을 골라 상담용 PDF를 생성합니다. 체크인 항목은 기본적으로 제외됩니다. 미리보기와 최종 동의를 거친 뒤 시스템 공유 화면에서 수신자를 선택합니다. |

질문은 기기 내 규칙으로 처리합니다. 습관별 비교에는 같은 기상일의 실제 수면과 체크인이 조건마다 최소 2일 필요합니다. 미기록과 샘플 수면은 비교에서 제외합니다. 이 비교는 관찰된 평균 차이를 보여주며 통계적 유의성·인과관계·진단을 판단하지 않습니다. 생성형 LLM API는 [설계안](docs/submission/LLM_API_Report_Update_2026-11-08.md)으로 정리되어 있습니다.

## 실행

macOS에서 Xcode 27 이상을 사용합니다. 최소 실행 대상은 **iOS 17 / watchOS 10**입니다.

```sh
open Jammanbo.xcodeproj
```

1. Xcode에서 `Jammanbo` 스킴과 iPhone 또는 iPhone 시뮬레이터를 선택한 뒤 실행합니다.
2. 실기기에서는 **Signing & Capabilities**에서 iPhone 앱과 임베드된 Watch 앱의 서명 Team을 설정합니다.
3. 실기기에서 **오늘 → Apple 건강 수면 기록 연결**을 눌러 권한을 허용하면 실제 기록을 읽습니다. 읽을 수 있는 기록이 없으면 앱에서 **샘플**로 표시된 데이터로 화면을 둘러볼 수 있습니다.
4. Watch에서 체크인하려면 iPhone과 페어링한 뒤 잠만보 동반 앱을 실행합니다. Watch에 저장된 체크인은 iPhone의 수신 확인을 받을 때까지 대기열에 남습니다.

### Apple 캘린더와 Google Calendar

- **계획 → iPhone 캘린더 가져오기 → 캘린더 연결**에서 iOS의 전체 접근을 허용하고, 반영할 캘린더를 선택합니다. 앱은 선택한 캘린더에서 수면에 영향을 주는 일정만 읽습니다. 종일·취소·한가함 일정은 제외됩니다.
- Google Calendar는 iPhone의 캘린더 계정에 Google을 추가하고 **캘린더**를 켜면 사용할 수 있습니다. Apple 캘린더 앱에 Google 일정이 표시된 뒤 잠만보에서 해당 캘린더를 선택합니다. Google과 iPhone 간 동기화는 iOS가 관리합니다. [Google 연결 안내](https://support.google.com/calendar/answer/99358?co=GENIE.Platform%3DiOS&hl=ko)
- 일정이 바뀌거나 앱으로 돌아오면 다시 읽습니다. **일정 새로고침**을 누르면 iOS에 원격 캘린더 갱신을 요청하고 기기에 반영된 일정을 다시 확인합니다.

## 코드와 검증

- `Jammanbo/`는 iPhone 화면과 HealthKit, EventKit, 질문 이력, 로컬 체크인과 PDF 생성을 담당합니다.
- `JammanboWatch/`와 `Shared/`는 Watch 체크인과 WatchConnectivity 전송·수신 확인을 담당합니다.
- 체크인·질문 이력·목표·수동 일정·선택한 캘린더 ID는 기기에 저장합니다. 조회한 수면과 캘린더 일정은 메모리에 보관합니다.

```sh
sh scripts/check_domain_logic.sh
xcodebuild -project Jammanbo.xcodeproj -scheme Jammanbo \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/JammanboDerivedData CODE_SIGNING_ALLOWED=NO build
```

도메인 검사 **116개**와 iPhone·Watch 시뮬레이터 빌드가 통과했습니다. iPhone 시뮬레이터에서 캘린더 일정 반영과 선택 해제, 음주 체크인 저장, 질문 이력 열기·삭제를 확인했습니다. 연결된 Google 계정의 동기화와 실제 Apple Watch의 체크인 전달은 실기기 확인이 남아 있습니다.

## 프로젝트 자료

아래 설계 문서와 고객 검증 자료는 11월 제출 당시 자료입니다. 12월에 추가된 캘린더 가져오기·음주·질문 이력의 구현 범위는 이 README와 현재 코드를 기준으로 확인합니다.

| 자료 | 편집 원본 | 열람용 |
| --- | --- | --- |
| SSRD 요구사항 | [DOCX](01_Jammanbo_SSRD.docx) | [PDF](output/pdf/01_Jammanbo_SSRD.pdf) · [요구사항](docs/requirements/SSRD.md) |
| UI/UX 기획안 | [PPTX](02_Jammanbo_UIUX.pptx) | [PDF](output/pdf/02_Jammanbo_UIUX.pdf) |
| SSAD 구조 명세 | [DOCX](03_Jammanbo_SSAD.docx) | [PDF](output/pdf/03_Jammanbo_SSAD.pdf) · [앱 구조](docs/architecture/Application_Structure.md) |
| 고객 검증 보고서 | [DOCX](05_Jammanbo_Customer_Validation.docx) | [테스트 계획](docs/user-test/Customer_Test_Packet.md) · [피드백 반영 기록](docs/qa/Feedback_P03_P05_2026-11-08.md) |

최신 데모 영상은 `output/video/Jammanbo_Demo_86s_2026-12-04.mp4`에 로컬로 보관합니다. 재생 순서와 발표 멘트는 [데모 타임라인](docs/submission/Demo_Timeline_2026-12-04.md)에 있습니다. 11월 제출본은 `17_잠만보.zip`, 수업 참고자료는 `local-reference/`에서 관리합니다. 이전 HTML 프로토타입과 문서 초안은 [보관함](docs/archive/README.md)에 있습니다.
