import ActivityKit
import SwiftUI
import WidgetKit

@main
struct RestWidgetBundle: WidgetBundle {
    var body: some Widget { RestLiveActivity() }
}

struct RestLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestAttributes.self) { context in
            // Lock screen
            HStack(spacing: 12) {
                Image(systemName: "dumbbell.fill").font(.title2).foregroundColor(.orange)
                Text(context.state.done ? "Rest is over" : "Resting").font(.headline).foregroundColor(.white)
                Spacer()
                Countdown(state: context.state)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(.orange)
            }
            .padding()
            .activityBackgroundTint(Color.black.opacity(0.85))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "dumbbell.fill").font(.title2).foregroundColor(.orange)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(state: context.state).font(.title.bold()).foregroundColor(.orange)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.done ? "Time for your next set" : "Resting…").foregroundColor(.secondary)
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill").foregroundColor(.orange)
            } compactTrailing: {
                Countdown(state: context.state).frame(maxWidth: 48).foregroundColor(.orange)
            } minimal: {
                Image(systemName: "timer").foregroundColor(.orange)
            }
        }
    }
}

struct Countdown: View {
    let state: RestAttributes.ContentState
    var body: some View {
        if state.done {
            Text("0:00").monospacedDigit()
        } else {
            Text(timerInterval: Date()...max(Date(), state.endDate), countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}
