import Foundation

enum WidgetActionService {
    static func checkIn(
        taskID: UUID,
        slotID: UUID,
        now: Date,
        storeURL: URL = WidgetStorage.storeURL(),
        snapshotURL: URL = WidgetStorage.snapshotURL(),
        calendar: Calendar = .current
    ) -> Bool {
        let coordinator = NSFileCoordinator(filePresenter: nil)
        var coordinationError: NSError?
        var operationError: Error?
        var didWrite = false
        coordinator.coordinate(
            writingItemAt: storeURL,
            options: .forMerging,
            error: &coordinationError
        ) { coordinatedURL in
            do {
                var data = try WidgetStorage.decoder().decode(
                    DailoData.self,
                    from: Data(contentsOf: coordinatedURL)
                )
                let dateKey = DateKey(containing: now, calendar: calendar)
                guard let task = data.tasks.first(where: { $0.id == taskID }),
                      task.occurringSlots(on: dateKey, calendar: calendar)
                        .contains(where: { $0.id == slotID }),
                      !data.checkIns.contains(where: {
                          $0.matches(taskID: taskID, slotID: slotID, dateKey: dateKey)
                      }) else { return }
                data.checkIns.append(
                    CheckIn(
                        taskID: taskID,
                        slotID: slotID,
                        dateKey: dateKey,
                        completedAt: now,
                        source: .widget
                    )
                )
                data.version += 1
                StreakRecorder.observe(data: &data, today: dateKey, calendar: calendar)
                try WidgetStorage.encoder().encode(data).write(to: coordinatedURL, options: .atomic)
                let snapshot = WidgetSnapshotBuilder.build(data: data, now: now, calendar: calendar)
                try WidgetStorage.encoder().encode(snapshot).write(to: snapshotURL, options: .atomic)
                didWrite = true
            } catch {
                operationError = error
            }
        }
        if let error = coordinationError ?? operationError as NSError? {
            print("Widget check-in failed: \(error.localizedDescription)")
        }
        return didWrite
    }
}
