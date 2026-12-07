// The iOS face of RecorderHost: a button per job and the output on screen. Launched with
// arguments, it runs that job and exits, so a terminal can drive it with
// `xcrun devicectl device process launch --console`.

#if os(iOS)
import SwiftUI

struct HostApp: App {
    var body: some Scene {
        WindowGroup { HostView() }
    }
}

struct HostView: View {
    @State private var running: Job?
    @State private var lastReport: URL?

    private let jobs: [Job] = [.drift(.onDevice), .drift(.cloud), .recordOnDevice, .record]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(jobs, id: \.title) { job in
                        Button(job.title) { start(job) }
                            .disabled(running != nil)
                    }
                }
                if let running {
                    Section { ProgressView("\(running.title)…") }
                }
                if let lastReport, let text = try? String(contentsOf: lastReport, encoding: .utf8) {
                    Section(lastReport.lastPathComponent) {
                        Text(text).font(.caption.monospaced()).textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("RecorderHost")
        }
        .task {
            let arguments = Array(CommandLine.arguments.dropFirst())
            guard !arguments.isEmpty else { return }
            guard let job = Job(arguments: arguments) else {
                print(Job.usage)
                exit(2)
            }
            running = job
            // A job takes minutes; if the phone auto-locks, iOS stops the app halfway.
            UIApplication.shared.isIdleTimerDisabled = true
            await job.run()
            exit(0)
        }
    }

    private func start(_ job: Job) {
        running = job
        UIApplication.shared.isIdleTimerDisabled = true
        Task {
            lastReport = await job.run()
            running = nil
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }
}
#endif
