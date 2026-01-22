//
//  GoalLiveActivityView.swift
//  Gamify
//
//  Created by Byron Gomez Jr on 1/12/26.
//
//  NOTE:
//  To add Live Activity support:
//  1. File > New > Target > Widget Extension
//  2. Name it "GamifyWidgets" or similar
//  3. Check "Include Live Activity"
//  4. Add this file to the widget extension target
//  5. Also add GoalAttributes.swift to the widget extension target
//

import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - Goal Live Activity Widget
struct GoalLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GoalActivityAttributes.self) { context in
            // Lock Screen / Banner UI
            LockScreenLiveActivityView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Regions
                DynamicIslandExpandedRegion(.leading) {
                    ExpandedLeadingView(context: context)
                }
                
                DynamicIslandExpandedRegion(.trailing) {
                    ExpandedTrailingView(context: context)
                }
                
                DynamicIslandExpandedRegion(.center) {
                    ExpandedCenterView(context: context)
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    ExpandedBottomView(context: context)
                }
            } compactLeading: {
                // Compact Leading (pill left side)
                CompactLeadingView(context: context)
            } compactTrailing: {
                // Compact Trailing (pill right side)
                CompactTrailingView(context: context)
            } minimal: {
                // Minimal (single circular view when multiple activities)
                MinimalView(context: context)
            }
        }
    }
}

// MARK: - Lock Screen Live Activity View
struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var shadowModeColor: Color {
        context.state.isInShadowMode ? .orange : .cyan
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Header
            HStack {
                // Category Icon
                Image(systemName: categoryIcon)
                    .font(.title3)
                    .foregroundColor(shadowModeColor)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.goalTitle)
                        .font(.headline)
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    Text(context.attributes.category.uppercased())
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.gray)
                        .tracking(1)
                }
                
                Spacer()
                
                // Progress
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.2), lineWidth: 4)
                        .frame(width: 44, height: 44)
                    
                    Circle()
                        .trim(from: 0, to: context.state.progress)
                        .stroke(shadowModeColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 44, height: 44)
                        .rotationEffect(.degrees(-90))
                    
                    Text("\(context.state.progressPercent)%")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            
            // Current Task
            HStack(spacing: 8) {
                Image(systemName: "target")
                    .font(.caption)
                    .foregroundColor(shadowModeColor)
                
                Text(context.state.currentTask)
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.1))
            .cornerRadius(8)
            
            // Stats Row
            HStack {
                // Streak
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.orange)
                    Text("\(context.state.streakDays)")
                        .font(.caption)
                        .fontWeight(.bold)
                }
                
                Spacer()
                
                // XP
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                    Text("\(context.state.xpEarned) XP")
                        .font(.caption)
                        .fontWeight(.bold)
                }
                
                Spacer()
                
                // Tasks
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("\(context.state.tasksDone)/\(context.state.totalTasks)")
                        .font(.caption)
                        .fontWeight(.bold)
                }
            }
            .foregroundColor(.white)
            
            // Urgency Message
            if context.state.isInShadowMode {
                Text(context.state.urgencyMessage)
                    .font(.caption)
                    .foregroundColor(.orange)
                    .italic()
                    .lineLimit(1)
            }
        }
        .padding()
        .background {
            if context.state.isInShadowMode {
                Color.black.opacity(0.95)
            } else {
                LinearGradient(
                    colors: [Color.black, Color.gray.opacity(0.2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
    }
    
    var categoryIcon: String {
        switch context.attributes.category {
        case "Career": return "briefcase.fill"
        case "Health": return "heart.fill"
        case "Mental": return "brain.head.profile"
        case "Financial": return "dollarsign.circle.fill"
        default: return "target"
        }
    }
}

// MARK: - Dynamic Island Expanded Views
struct ExpandedLeadingView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "bolt.fill")
                .font(.title2)
                .foregroundColor(.cyan)
            
            Text("\(context.state.streakDays)")
                .font(.caption2)
                .fontWeight(.bold)
        }
    }
}

struct ExpandedTrailingView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text("\(context.state.progressPercent)%")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.cyan)
            
            Text("COMPLETE")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)
        }
    }
}

struct ExpandedCenterView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var body: some View {
        Text(context.attributes.goalTitle)
            .font(.headline)
            .lineLimit(1)
    }
}

struct ExpandedBottomView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var shadowColor: Color {
        context.state.isInShadowMode ? .orange : .cyan
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Current Task
            HStack(spacing: 8) {
                Circle()
                    .stroke(shadowColor, lineWidth: 2)
                    .frame(width: 16, height: 16)
                
                Text(context.state.currentTask)
                    .font(.callout)
                    .lineLimit(1)
            }
            
            // Urgency Message
            Text(context.state.urgencyMessage)
                .font(.caption2)
                .foregroundColor(context.state.isInShadowMode ? .orange : .secondary)
                .italic()
                .lineLimit(1)
            
            // Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 4)
                    
                    RoundedRectangle(cornerRadius: 2)
                        .fill(shadowColor)
                        .frame(width: geo.size.width * context.state.progress, height: 4)
                }
            }
            .frame(height: 4)
        }
    }
}

// MARK: - Dynamic Island Compact Views
struct CompactLeadingView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var body: some View {
        Image(systemName: context.state.isInShadowMode ? "exclamationmark.triangle.fill" : "bolt.fill")
            .foregroundColor(context.state.isInShadowMode ? .orange : .cyan)
    }
}

struct CompactTrailingView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var body: some View {
        Text("\(context.state.progressPercent)%")
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundColor(context.state.isInShadowMode ? .orange : .cyan)
    }
}

// MARK: - Minimal View
struct MinimalView: View {
    let context: ActivityViewContext<GoalActivityAttributes>
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(context.state.isInShadowMode ? Color.orange : Color.cyan, lineWidth: 2)
            
            Text("\(context.state.progressPercent)")
                .font(.system(size: 10, weight: .bold))
        }
    }
}

// MARK: - Widget Bundle (add to your WidgetBundle if you have one)
// @main
// struct GamifyWidgets: WidgetBundle {
//     var body: some Widget {
//         GoalLiveActivity()
//     }
// }
