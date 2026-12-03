import Combine
import EventKit
import Foundation

struct CalendarChoice: Identifiable {
    let id: String
    let title: String
    let account: String
}

struct ImportedCalendarEvent: Identifiable {
    struct ID: Hashable {
        let calendar: String
        let event: String
        let start: Date
    }

    let id: ID
    let calendarTitle: String
    let commitment: PlanCommitment
}

@MainActor
final class CalendarImportStore: ObservableObject {
    @Published private(set) var authorization = EKEventStore.authorizationStatus(for: .event)
    @Published private(set) var choices: [CalendarChoice] = []
    @Published private(set) var selectedIDs: Set<String>
    @Published private(set) var isRequestingAccess = false
    @Published private(set) var accessError = false
    @Published private var snapshot: Snapshot?

    private struct Snapshot {
        let window: DateInterval
        let events: [ImportedCalendarEvent]
    }

    private static let selectionKey = "jammanbo.selectedCalendarIDs"
    private let defaults: UserDefaults
    private let eventStore = EKEventStore()
    private var currentWindow: DateInterval?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        selectedIDs = Set(defaults.stringArray(forKey: Self.selectionKey) ?? [])
    }

    var hasSelectedCalendars: Bool {
        choices.contains { selectedIDs.contains($0.id) }
    }

    func events(in window: DateInterval) -> [ImportedCalendarEvent] {
        guard authorization == .fullAccess, let snapshot, snapshot.window == window else { return [] }
        return snapshot.events
    }

    func requestAccess() async {
        guard !isRequestingAccess else { return }
        isRequestingAccess = true
        accessError = false
        defer { isRequestingAccess = false }
        do {
            _ = try await eventStore.requestFullAccessToEvents()
        } catch {
            accessError = true
        }
        if let currentWindow { refresh(for: currentWindow) }
    }

    func setSelected(_ selected: Bool, id: String, window: DateInterval) {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess,
              choices.contains(where: { $0.id == id }) else {
            refresh(for: window)
            return
        }
        if selected {
            selectedIDs.insert(id)
        } else {
            selectedIDs.remove(id)
        }
        defaults.set(selectedIDs.sorted(), forKey: Self.selectionKey)
        refresh(for: window)
    }

    func sync(for window: DateInterval) {
        if EKEventStore.authorizationStatus(for: .event) == .fullAccess {
            eventStore.refreshSourcesIfNecessary()
        }
        refresh(for: window)
    }

    func refresh(for window: DateInterval) {
        currentWindow = window
        authorization = EKEventStore.authorizationStatus(for: .event)
        guard authorization == .fullAccess else {
            choices = []
            snapshot = nil
            return
        }
        accessError = false
        // Discard cached EventKit objects so edits made in Calendar are read from the saved store.
        eventStore.reset()
        let calendars = eventStore.calendars(for: .event).sorted {
            let left = ($0.source.title, $0.title, $0.calendarIdentifier)
            let right = ($1.source.title, $1.title, $1.calendarIdentifier)
            return left < right
        }
        choices = calendars.map { CalendarChoice(id: $0.calendarIdentifier, title: $0.title, account: $0.source.title) }
        let selected = calendars.filter { selectedIDs.contains($0.calendarIdentifier) }
        guard !selected.isEmpty else {
            snapshot = nil
            return
        }

        let predicate = eventStore.predicateForEvents(withStart: window.start, end: window.end, calendars: selected)
        var seen = Set<ImportedCalendarEvent.ID>()
        let events = eventStore.events(matching: predicate).compactMap { event -> ImportedCalendarEvent? in
            guard !event.isAllDay, event.status != .canceled, event.availability != .free,
                  let start = event.startDate, let end = event.endDate, let calendar = event.calendar,
                  end > start, start < window.end, end > window.start else { return nil }

            let id = ImportedCalendarEvent.ID(calendar: calendar.calendarIdentifier, event: event.calendarItemIdentifier, start: start)
            guard seen.insert(id).inserted else { return nil }
            let title = event.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return ImportedCalendarEvent(id: id, calendarTitle: calendar.title,
                commitment: PlanCommitment(title: title.isEmpty ? "제목 없는 일정" : title, start: start, end: end))
        }
        snapshot = Snapshot(window: window, events: events.sorted { $0.commitment.start < $1.commitment.start })
    }
}
