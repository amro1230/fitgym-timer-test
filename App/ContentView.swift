import SwiftUI

struct ContentView: View {
    @EnvironmentObject var rest: RestTimer
    private let times = [30, 60, 90, 120]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("FitGym Timer").font(.largeTitle.bold())
                Text("Test app: sound on silent, your own sound, and the Dynamic Island countdown.")
                    .font(.subheadline).foregroundColor(.secondary)

                Group {
                    if let end = rest.endDate {
                        Text(timerInterval: Date()...max(Date(), end), countsDown: true)
                    } else {
                        Text("0:00")
                    }
                }
                .font(.system(size: 84, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(rest.endDate == nil ? .secondary : .orange)
                .frame(maxWidth: .infinity)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(times, id: \.self) { s in
                        Button(fmt(s)) { rest.start(s) }.buttonStyle(Big(main: true))
                    }
                }
                Button("Quick test (10 sec)") { rest.start(10) }.buttonStyle(Big(main: false))
                Button("Cancel") { rest.cancel() }.buttonStyle(Big(main: false))

                Card(title: "Sound") {
                    Picker("Sound", selection: $rest.sound) {
                        ForEach(RestSound.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    Button("▶︎ Play this sound now") { rest.preview() }.buttonStyle(Big(main: false))
                }

                Card(title: "Options") {
                    Toggle("Countdown in Dynamic Island", isOn: $rest.useIsland)
                    if rest.useIsland {
                        Text("If you don't start another timer, remove 0:00 after:").font(.subheadline).foregroundColor(.secondary)
                        Picker("Remove 0:00 after", selection: $rest.clearAfter) {
                            ForEach([3, 5, 10], id: \.self) { Text("\($0) min").tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    Toggle("Also show a notification", isOn: $rest.alsoNotify)
                        .onChange(of: rest.alsoNotify) { on in if on { rest.requestNotify() } }
                }

                Card(title: "Test results") {
                    if rest.log.isEmpty {
                        Text("No tests yet").foregroundColor(.secondary)
                    }
                    ForEach(Array(rest.log.enumerated()), id: \.offset) { _, line in
                        Text(line).font(.footnote.monospaced())
                    }
                    if !rest.log.isEmpty {
                        Button("Clear results") { rest.clearLog() }.font(.footnote)
                    }
                }

                Text("How to test: turn on silent mode, put your headphones in, start a timer, then lock the phone. You should hear the sound when the time is up, and see the countdown in the Dynamic Island and on the lock screen.")
                    .font(.footnote).foregroundColor(.secondary)
            }
            .padding()
        }
    }
}

struct Card<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.semibold)).foregroundColor(.secondary)
            content
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.11))
        .cornerRadius(16)
    }
}

struct Big: ButtonStyle {
    let main: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.bold())
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background((main ? Color.orange : Color(white: 0.2)).opacity(configuration.isPressed ? 0.6 : 1))
            .foregroundColor(main ? .black : .white)
            .cornerRadius(14)
    }
}
