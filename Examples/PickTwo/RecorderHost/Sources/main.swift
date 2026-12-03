// RecorderHost: the signed app that PickTwo's Private Cloud Compute work needs. PCC needs the
// com.apple.developer.private-cloud-compute entitlement, which only a signed app can have; this
// app has it and nothing else. It runs on a Mac and on an iPhone or iPad.
//
//   (no argument)    record the PCC tapes
//   drift ondevice   ask this device's on-device model the on-device tapes again
//   drift cloud      ask Private Cloud Compute the cloud- tapes again
//
// On a Mac it runs from the terminal and exits. On iOS it shows the output on screen; launched
// with arguments (xcrun devicectl ... launch --console) it runs them and exits.
// See ../README.md ("Recording Private Cloud Compute", "Drift on an iPhone").

#if os(iOS)
HostApp.main()
#else
import Foundation

guard let job = Job(arguments: Array(CommandLine.arguments.dropFirst())) else {
    print(Job.usage)
    exit(2)
}
await job.run()
#endif
