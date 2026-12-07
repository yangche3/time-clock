import AppKit
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

/// Text being typed in the panel. Kept in an object (not @State) so the app also
/// builds with only the Command Line Tools installed.
@MainActor
@Observable
final class MenuUIState {
    var newTaskName = ""
    var editingTaskID: UUID?
    var editingName = ""
}

/// The panel that opens when you click the menu bar icon.
struct MenuView: View {
    @Environment(TimeStore.self) private var store
    @Bindable var ui: MenuUIState
    @AppStorage("statsPeriod") private var period: StatsPeriod = .today

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            currentTimer
                .padding(14)

            Divider()

            Picker("Period", selection: $period) {
                ForEach(StatsPeriod.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            taskList

            Divider()

            addTaskField
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

            Divider()

            footer
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
        }
        .frame(width: 320)
        .onAppear { store.now = Date() }
    }

    // MARK: - Sections

    @ViewBuilder
    private var currentTimer: some View {
        if let task = store.runningTask {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.name)
                        .font(.headline)
                        .lineLimit(1)
                    // The task's total for the selected period, so it carries on from earlier time.
                    Text(DurationFormat.clock(store.total(for: task, in: period)))
                        .font(.system(size: 30, weight: .medium, design: .rounded))
                        .monospacedDigit()
                    Text("\(period.rawValue) · this session \(DurationFormat.clock(store.runningElapsed))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                Button {
                    store.discardRunning()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .help("Discard this timer without saving it")

                Button {
                    store.stop()
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .help("Stop and save")
            }
        } else {
            HStack {
                Image(systemName: "clock")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("No timer running")
                        .font(.headline)
                    Text(store.tasks.isEmpty ? "Add a task below to get started." : "Press ▶ on a task to start.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
    }

    @ViewBuilder
    private var taskList: some View {
        if store.tasks.isEmpty {
            Text("No tasks yet")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
        } else {
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(store.tasks) { task in
                        taskRow(task)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
            .frame(maxHeight: 320)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func taskRow(_ task: TaskItem) -> some View {
        let running = store.isRunning(task)
        return HStack(spacing: 10) {
            Button {
                store.toggle(task)
            } label: {
                Image(systemName: running ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title2)
                    .foregroundStyle(running ? Color.red : Color.accentColor)
            }
            .buttonStyle(.borderless)
            .help(running ? "Stop" : "Start timer")

            if ui.editingTaskID == task.id {
                TextField("Task name", text: $ui.editingName)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        store.rename(task, to: ui.editingName)
                        ui.editingTaskID = nil
                    }
                    .onExitCommand { ui.editingTaskID = nil }
            } else {
                Text(task.name)
                    .fontWeight(running ? .semibold : .regular)
                    .lineLimit(1)
                Spacer()
                Text(DurationFormat.short(store.total(for: task, in: period)))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(running ? Color.accentColor.opacity(0.12) : Color.clear)
        )
        .contentShape(Rectangle())
        .contextMenu {
            Button("Rename") {
                ui.editingName = task.name
                ui.editingTaskID = task.id
            }
            Divider()
            Button("Delete Task and Its History", role: .destructive) {
                store.delete(task)
            }
        }
    }

    private var addTaskField: some View {
        HStack {
            TextField("New task…", text: $ui.newTaskName)
                .textFieldStyle(.roundedBorder)
                .onSubmit(addAndStart)
            Button("Start", action: addAndStart)
                .disabled(ui.newTaskName.trimmingCharacters(in: .whitespaces).isEmpty)
                .help("Add this task and start its timer")
        }
    }

    private var footer: some View {
        HStack {
            Text("\(period.rawValue): \(DurationFormat.short(store.grandTotal(in: period)))")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer()
            Menu {
                Toggle("Open at Login", isOn: launchAtLogin)
                Button("Export CSV…", action: exportCSV)
                Divider()
                Button("Quit Time Clock") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            } label: {
                Image(systemName: "gearshape")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
    }

    // MARK: - Actions

    private func addAndStart() {
        guard let task = store.addTask(named: ui.newTaskName) else { return }
        store.start(task)
        ui.newTaskName = ""
    }

    private var launchAtLogin: Binding<Bool> {
        Binding(
            get: { SMAppService.mainApp.status == .enabled },
            set: { enabled in
                do {
                    if enabled {
                        try SMAppService.mainApp.register()
                    } else {
                        try SMAppService.mainApp.unregister()
                    }
                } catch {
                    NSLog("TimeClock: could not change login item: \(error)")
                }
            }
        )
    }

    private func exportCSV() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "time-clock.csv"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.csv().write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSLog("TimeClock: could not export CSV: \(error)")
        }
    }
}
