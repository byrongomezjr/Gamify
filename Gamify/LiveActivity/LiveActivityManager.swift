//
//  LiveActivityManager.swift
//  Gamify
//
//  Created by Byron Gomez Jr on 1/12/26.
//

import Foundation
import ActivityKit
import SwiftUI

// MARK: - Live Activity Manager
@Observable
class LiveActivityManager {
    static let shared = LiveActivityManager()
    
    private var currentActivity: Activity<GoalActivityAttributes>?
    
    var isActivityActive: Bool {
        currentActivity != nil
    }
    
    // MARK: - Start Activity
    func startActivity(for goal: Goal) {
        // Check if Live Activities are supported
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("Live Activities are not enabled")
            return
        }
        
        // End any existing activity first
        endActivity()
        
        // Create attributes
        let attributes = GoalActivityAttributes(
            goalId: goal.id.uuidString,
            goalTitle: goal.title,
            category: goal.category.rawValue,
            targetDateTimestamp: goal.targetDate.timeIntervalSince1970,
            whyAnswer: goal.whyAnswer
        )
        
        // Get current task
        let currentTask = goal.dailyTasks.first(where: { !$0.isCompleted })?.mva ?? "No tasks remaining"
        
        // Calculate urgency message
        let urgencyMessage = generateUrgencyMessage(for: goal)
        
        // Create initial state
        let initialState = GoalActivityAttributes.ContentState(
            progress: goal.progress,
            currentTask: currentTask,
            urgencyMessage: urgencyMessage,
            streakDays: goal.streakDays,
            xpEarned: goal.xpPoints,
            tasksDone: goal.dailyTasks.filter { $0.isCompleted }.count,
            totalTasks: goal.dailyTasks.count,
            isInShadowMode: ThemeManager.shared.isInShadowMode
        )
        
        // Start the activity
        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: .init(state: initialState, staleDate: nil),
                pushType: nil
            )
            currentActivity = activity
            print("Started Live Activity with ID: \(activity.id)")
        } catch {
            print("Error starting Live Activity: \(error)")
        }
    }
    
    // MARK: - Update Activity
    func updateActivity(for goal: Goal) {
        guard let activity = currentActivity else { return }
        
        let currentTask = goal.dailyTasks.first(where: { !$0.isCompleted })?.mva ?? "All tasks complete! 🎉"
        let urgencyMessage = generateUrgencyMessage(for: goal)
        
        let updatedState = GoalActivityAttributes.ContentState(
            progress: goal.progress,
            currentTask: currentTask,
            urgencyMessage: urgencyMessage,
            streakDays: goal.streakDays,
            xpEarned: goal.xpPoints,
            tasksDone: goal.dailyTasks.filter { $0.isCompleted }.count,
            totalTasks: goal.dailyTasks.count,
            isInShadowMode: ThemeManager.shared.isInShadowMode
        )
        
        Task {
            await activity.update(
                ActivityContent(state: updatedState, staleDate: nil)
            )
        }
    }
    
    // MARK: - End Activity
    func endActivity() {
        guard let activity = currentActivity else { return }
        
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
            currentActivity = nil
        }
    }
    
    // MARK: - End Activity with Final State
    func endActivityWithSuccess(for goal: Goal) {
        guard let activity = currentActivity else { return }
        
        let finalState = GoalActivityAttributes.ContentState(
            progress: 1.0,
            currentTask: "Mission Complete!",
            urgencyMessage: "You did it! Your future self thanks you.",
            streakDays: goal.streakDays,
            xpEarned: goal.xpPoints,
            tasksDone: goal.dailyTasks.count,
            totalTasks: goal.dailyTasks.count,
            isInShadowMode: false
        )
        
        Task {
            await activity.end(
                ActivityContent(state: finalState, staleDate: nil),
                dismissalPolicy: .default
            )
            currentActivity = nil
        }
    }
    
    // MARK: - Generate Urgency Message
    private func generateUrgencyMessage(for goal: Goal) -> String {
        let calendar = Calendar.current
        let now = Date()
        
        // Check if user is falling behind
        if ThemeManager.shared.missedDays > 0 {
            // Anti-ghosting protocol
            let messages = [
                "You said this was for: \(goal.whyAnswer.prefix(50))...",
                "Your future self is counting on you.",
                "\(ThemeManager.shared.missedDays) day\(ThemeManager.shared.missedDays == 1 ? "" : "s") without progress. Don't let it become a habit.",
                "The 'Current You' is winning. Take back control."
            ]
            return messages.randomElement() ?? messages[0]
        }
        
        // Time-based urgency
        let hour = calendar.component(.hour, from: now)
        
        if hour < 12 {
            return "Morning power hour. Start strong."
        } else if hour < 17 {
            return "Prime focus time. Make it count."
        } else if hour < 21 {
            return "Don't let today slip away."
        } else {
            return "Final hours. One task before rest."
        }
    }
    
    // MARK: - Check Activity Status
    func refreshActivityState() {
        // Get all ongoing activities and find ours
        for activity in Activity<GoalActivityAttributes>.activities {
            if currentActivity == nil {
                currentActivity = activity
            }
        }
    }
}

// MARK: - Goal Extension for Live Activity
extension Goal {
    func startLiveActivity() {
        LiveActivityManager.shared.startActivity(for: self)
    }
    
    func updateLiveActivity() {
        LiveActivityManager.shared.updateActivity(for: self)
    }
    
    func endLiveActivity() {
        LiveActivityManager.shared.endActivity()
    }
}
