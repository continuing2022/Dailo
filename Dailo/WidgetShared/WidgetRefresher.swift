import Foundation
import WidgetKit

@MainActor
final class WidgetRefresher {
    private let snapshotURL: URL

    init(snapshotURL: URL = WidgetStorage.snapshotURL()) {
        self.snapshotURL = snapshotURL
    }

    func refresh(data: DailoData, now: Date) throws {
        let snapshot = WidgetSnapshotBuilder.build(data: data, now: now)
        try WidgetStorage.encoder().encode(snapshot).write(to: snapshotURL, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
