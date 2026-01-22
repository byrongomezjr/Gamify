//
//  GoalAttributes.swift
//  Gamify
//
//  Created by Byron Gomez Jr on 1/12/26.
//

import Foundation
import ActivityKit

// MARK: - Goal Live Activity Attributes
struct GoalActivityAttributes: ActivityAttributes {
    
    /// Dynamic data that changes during the activity
    public struct ContentState: Codable, Hashable {
        var progress: Double
        var currentTask: String
        var urgencyMessage: String
        var streakDays: Int
        var xpEarned: Int
        var tasksDone: Int
        var totalTasks: Int
        var isInShadowMode: Bool
        
        // Computed property for display
        var progressPercent: Int {
            Int(progress * 100)
        }
    }
    
    // Static data about the goal (set when activity starts)
    var goalId: String
    var goalTitle: String
    var category: String
    var targetDateTimestamp: Double
    var whyAnswer: String
    
    // Computed property
    var targetDate: Date {
        Date(timeIntervalSince1970: targetDateTimestamp)
    }
}
