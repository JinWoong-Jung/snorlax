import EventKit
import SwiftUI
import UIKit

struct CalendarImportCard: View {
    @ObservedObject var store: CalendarImportStore
    @Environment(\.openURL) private var openURL
    @State private var showingCalendarChoices = false
    let window: DateInterval

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("iPhone 캘린더 가져오기", systemImage: "calendar.badge.clock")
                    .foregroundStyle(JammanboPalette.accent)
                switch store.authorization {
                case .notDetermined:
                    Text("선택한 캘린더의 일정을 읽어 취침 제안에 반영합니다. iOS에서 일정을 읽으려면 전체 접근을 허용해야 합니다.")
                        .foregroundStyle(JammanboPalette.muted)
                    Button(store.isRequestingAccess ? "권한 확인 중…" : "캘린더 연결") {
                        store.refresh(for: window)
                        Task { await store.requestAccess() }
                    }
                    .disabled(store.isRequestingAccess)
                case .fullAccess:
                    calendarSelection
                case .restricted:
                    Text("기기 설정으로 캘린더 사용이 제한되어 있습니다. 일정을 직접 입력할 수 있습니다.")
                        .foregroundStyle(JammanboPalette.muted)
                default:
                    Text("일정을 가져오려면 설정에서 잠만보의 캘린더 전체 접근을 허용해 주세요.")
                        .foregroundStyle(JammanboPalette.muted)
                    Button("잠만보 설정 열기") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                if store.accessError {
                    Text("캘린더 접근을 확인하지 못했습니다. 다시 시도하거나 iPhone 설정을 확인해 주세요.")
                        .foregroundStyle(JammanboPalette.coral)
                }
                DisclosureGroup("Google Calendar 연결 방법") {
                    Text("iPhone 설정에서 Google 계정을 추가하고 캘린더를 켜세요. Apple 캘린더 앱에 Google 일정이 표시되면 여기서 그 캘린더를 선택할 수 있습니다.")
                        .padding(.top, 6)
                        .foregroundStyle(JammanboPalette.muted)
                }
                .font(.footnote)
            }
            .font(.subheadline)
        }
    }

    private var calendarSelection: some View {
        Group {
            let selectedCount = store.choices.filter { store.selectedIDs.contains($0.id) }.count
            if store.choices.isEmpty {
                Text("iPhone에 연결된 캘린더가 없습니다.")
                    .foregroundStyle(JammanboPalette.muted)
            } else {
                DisclosureGroup("캘린더 선택 (\(selectedCount)개)", isExpanded: $showingCalendarChoices) {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(store.choices) { choice in
                            Toggle(isOn: Binding(
                                get: { store.selectedIDs.contains(choice.id) },
                                set: { store.setSelected($0, id: choice.id, window: window) }
                            )) {
                                VStack(alignment: .leading) {
                                    Text(choice.title)
                                    Text(choice.account).font(.caption).foregroundStyle(JammanboPalette.muted)
                                }
                            }
                        }
                    }
                    .padding(.top, 8)
                }
            }
            if store.hasSelectedCalendars {
                let events = store.events(in: window)
                if events.isEmpty {
                    Text("이번 수면 계획에 반영할 캘린더 일정이 없습니다.")
                        .foregroundStyle(JammanboPalette.muted)
                }
                ForEach(events) { event in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(event.commitment.title)
                        Text("\(event.calendarTitle) · \(dateLabel(event.commitment.start)) ~ \(dateLabel(event.commitment.end))")
                            .font(.caption).foregroundStyle(JammanboPalette.muted)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("Apple 캘린더에 반영된 변경 사항을 가져옵니다. 종일 일정과 '한가함'으로 표시된 일정은 제외합니다.")
                    .font(.caption).foregroundStyle(JammanboPalette.muted)
            }
            Button { store.sync(for: window) } label: {
                Label("일정 새로고침", systemImage: "arrow.clockwise")
            }
        }
    }

    private func dateLabel(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().hour().minute())
    }
}
