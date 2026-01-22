//
//  ContentView.swift
//  Gamify
//
//  Created by Byron Gomez Jr on 1/12/26.
//

import SwiftUI
import SwiftData
import PhotosUI
import UserNotifications

// MARK: - Theme Manager (Shadow Mode)
@Observable
class ThemeManager {
    static let shared = ThemeManager()
    
    var shadowLevel: Double = 0.0 // 0 = Vibrant, 1 = Full Shadow
    var missedDays: Int = 0
    
    var isInShadowMode: Bool { shadowLevel > 0.3 }
    
    // UI Modifiers based on shadow level
    var brightness: Double { -shadowLevel * 0.3 }
    var saturation: Double { 1.0 - (shadowLevel * 0.6) }
    var glitchIntensity: Double { shadowLevel * 0.5 }
    
    var accentColor: Color {
        if shadowLevel > 0.6 { return .red.opacity(0.7) }
        if shadowLevel > 0.3 { return .orange }
        return .cyan
    }
    
    func updateShadowMode(for goal: Goal) {
        guard let lastCompleted = goal.lastCompletedDate else {
            // Never completed - increase shadow
            let daysSinceCreation = Calendar.current.dateComponents([.day], from: goal.createdDate, to: Date()).day ?? 0
            shadowLevel = min(1.0, Double(daysSinceCreation) * 0.15)
            missedDays = daysSinceCreation
            return
        }
        
        let daysSinceCompletion = Calendar.current.dateComponents([.day], from: lastCompleted, to: Date()).day ?? 0
        missedDays = max(0, daysSinceCompletion - 1)
        
        // Shadow increases after missing days
        if daysSinceCompletion <= 1 {
            shadowLevel = max(0, shadowLevel - 0.2) // Recovering
        } else {
            shadowLevel = min(1.0, Double(daysSinceCompletion - 1) * 0.25)
        }
    }
    
    func resetShadow() {
        withAnimation(.easeOut(duration: 0.5)) {
            shadowLevel = 0
            missedDays = 0
        }
    }
}

// MARK: - Haptics Manager
class HapticsManager {
    static let shared = HapticsManager()
    
    private let lightFeedback = UIImpactFeedbackGenerator(style: .light)
    private let mediumFeedback = UIImpactFeedbackGenerator(style: .medium)
    private let heavyFeedback = UIImpactFeedbackGenerator(style: .heavy)
    private let notificationFeedback = UINotificationFeedbackGenerator()
    
    func prepare() {
        lightFeedback.prepare()
        mediumFeedback.prepare()
        heavyFeedback.prepare()
    }
    
    func taskCompleted() {
        mediumFeedback.impactOccurred()
    }
    
    func milestoneAchieved() {
        // Heavy "thud" for milestone achievement
        heavyFeedback.impactOccurred(intensity: 1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.heavyFeedback.impactOccurred(intensity: 0.7)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.heavyFeedback.impactOccurred(intensity: 0.5)
        }
    }
    
    func streakCelebration(days: Int) {
        notificationFeedback.notificationOccurred(.success)
        
        // Multiple pulses for longer streaks
        let pulseCount = min(days / 7, 5)
        for i in 0..<pulseCount {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.15) {
                self.heavyFeedback.impactOccurred()
            }
        }
    }
    
    func proofValidated() {
        notificationFeedback.notificationOccurred(.success)
    }
    
    func warning() {
        notificationFeedback.notificationOccurred(.warning)
    }
    
    func buttonTap() {
        lightFeedback.impactOccurred()
    }
}

// MARK: - Notification Manager
class NotificationManager {
    static let shared = NotificationManager()
    
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            print("Notifications permission: \(granted)")
        }
    }
    
    func scheduleMorningInspiration(goal: Goal) {
        let content = UNMutableNotificationContent()
        content.title = "🌅 Rise, Architect"
        content.body = "The version of you that succeeds is waiting. Your goal: \(goal.title)"
        content.sound = .default
        
        var dateComponents = DateComponents()
        dateComponents.hour = 7
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "morning-\(goal.id)", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func scheduleMidDayNudge(goal: Goal) {
        let content = UNMutableNotificationContent()
        content.title = "⚡ Mission Check-In"
        content.body = "Your goal is \(Int(goal.progress * 100))% complete. The 'Current You' wants to scroll; the 'Future You' wants progress. Choice is yours."
        content.sound = .default
        
        var dateComponents = DateComponents()
        dateComponents.hour = 14
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "midday-\(goal.id)", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func scheduleEveningAudit(goal: Goal, whyAnswer: String) {
        let content = UNMutableNotificationContent()
        content.title = "🌙 Evening Audit"
        content.body = "Did you provide Proof of Work today? Remember: \(whyAnswer.prefix(100))"
        content.sound = .default
        
        var dateComponents = DateComponents()
        dateComponents.hour = 20
        dateComponents.minute = 0
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "evening-\(goal.id)", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func scheduleUrgencyReminder(goal: Goal, hours: Int) {
        let content = UNMutableNotificationContent()
        content.title = "⏰ Time Is Running"
        content.body = "The clock is ticking on the version of you that succeeds. You have \(hours) hours left to complete today's mission."
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(hours * 3600), repeats: false)
        let request = UNNotificationRequest(identifier: "urgency-\(goal.id)-\(Date())", content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func cancelAllNotifications(for goal: Goal) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [
            "morning-\(goal.id)",
            "midday-\(goal.id)",
            "evening-\(goal.id)"
        ])
    }
}

// MARK: - Data Models
@Model
class Goal {
    var id: UUID
    var title: String
    var category: GoalCategory
    var createdDate: Date
    var targetDate: Date
    var progress: Double
    var answers: [String]
    @Relationship(deleteRule: .cascade) var milestones: [Milestone]
    @Relationship(deleteRule: .cascade) var dailyTasks: [DailyTask]
    var streakDays: Int
    var lastCompletedDate: Date?
    var isActive: Bool
    var xpPoints: Int
    
    // Computed property for the "why" answer (question 6)
    var whyAnswer: String {
        answers.count > 5 ? answers[5] : "your future self"
    }
    
    // Computed property for obstacle (question 3)
    var obstacle: String {
        answers.count > 2 ? answers[2] : "procrastination"
    }
    
    // Computed property for micro-action (question 7)
    var microAction: String {
        answers.count > 6 ? answers[6] : "take one small step"
    }
    
    init(title: String, category: GoalCategory, targetDate: Date, answers: [String]) {
        self.id = UUID()
        self.title = title
        self.category = category
        self.createdDate = Date()
        self.targetDate = targetDate
        self.progress = 0.0
        self.answers = answers
        self.milestones = []
        self.dailyTasks = []
        self.streakDays = 0
        self.isActive = true
        self.xpPoints = 0
    }
    
    func updateProgress() {
        guard !dailyTasks.isEmpty else { 
            progress = 0
            return 
        }
        let completedTasks = dailyTasks.filter { $0.isCompleted }.count
        progress = Double(completedTasks) / Double(dailyTasks.count)
    }
    
    func updateStreak() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let lastDate = lastCompletedDate {
            let lastDay = calendar.startOfDay(for: lastDate)
            let dayDifference = calendar.dateComponents([.day], from: lastDay, to: today).day ?? 0
            
            if dayDifference == 0 {
                // Same day, no streak change
            } else if dayDifference == 1 {
                // Consecutive day
                streakDays += 1
                HapticsManager.shared.streakCelebration(days: streakDays)
            } else {
                // Streak broken
                streakDays = 1
            }
        } else {
            streakDays = 1
        }
        
        lastCompletedDate = Date()
    }
}

@Model
class Milestone {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var targetWeek: Int
    @Relationship(deleteRule: .cascade) var weeklyObjectives: [WeeklyObjective]
    
    init(title: String, targetWeek: Int = 0) {
        self.id = UUID()
        self.title = title
        self.isCompleted = false
        self.targetWeek = targetWeek
        self.weeklyObjectives = []
    }
}

@Model
class WeeklyObjective {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var weekNumber: Int
    
    init(title: String, weekNumber: Int = 0) {
        self.id = UUID()
        self.title = title
        self.isCompleted = false
        self.weekNumber = weekNumber
    }
}

@Model
class DailyTask {
    var id: UUID
    var title: String
    var mva: String // Minimum Viable Action
    var isCompleted: Bool
    var proofOfWorkImage: Data?
    var completedDate: Date?
    var scheduledDate: Date
    var xpReward: Int
    
    init(title: String, mva: String, scheduledDate: Date = Date(), xpReward: Int = 10) {
        self.id = UUID()
        self.title = title
        self.mva = mva
        self.isCompleted = false
        self.scheduledDate = scheduledDate
        self.xpReward = xpReward
    }
}

enum GoalCategory: String, Codable, CaseIterable {
    case career = "Career"
    case health = "Health"
    case mental = "Mental"
    case financial = "Financial"
    
    var icon: String {
        switch self {
        case .career: return "briefcase.fill"
        case .health: return "heart.fill"
        case .mental: return "brain.head.profile"
        case .financial: return "dollarsign.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .career: return .blue
        case .health: return .green
        case .mental: return .purple
        case .financial: return .orange
        }
    }
}

// MARK: - Daily Check-In Questions
struct DailyQuestion {
    let id: String
    let type: QuestionType
    let text: String
    let icon: String
    
    enum QuestionType {
        case anticipation
        case visual
        case obstacle
        case gratitude
        case identity
    }
    
    static let questions: [DailyQuestion] = [
        DailyQuestion(id: "anticipation", type: .anticipation, text: "What is one event today that might tempt you to skip your task, and what is your 'If-Then' plan to beat it?", icon: "exclamationmark.shield"),
        DailyQuestion(id: "visual", type: .visual, text: "Describe the first thing you will buy or do once your Progress Meter hits 100%.", icon: "eye.fill"),
        DailyQuestion(id: "obstacle", type: .obstacle, text: "Looking at yesterday, what was your biggest time-waste? How do we delete that today?", icon: "trash.fill"),
        DailyQuestion(id: "gratitude", type: .gratitude, text: "What is one thing you're grateful for that connects to your goal?", icon: "heart.fill"),
        DailyQuestion(id: "identity", type: .identity, text: "Complete this: 'I am the type of person who...'", icon: "person.fill.checkmark")
    ]
    
    static func questionForToday() -> DailyQuestion {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        return questions[dayOfYear % questions.count]
    }
}

// MARK: - Goal Architect View
struct GoalArchitectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var currentInput = ""
    @State private var answers: [String] = []
    @State private var selectedCategory: GoalCategory = .health
    @State private var showingCompletion = false
    @State private var animateQuestion = false
    
    let questions = [
        "In one sentence, what is your challenging but attainable goal for the next 3 months?",
        "Close your eyes. It's 3 months from now and you succeeded. What is the first thing you notice in your physical environment?",
        "What is the internal thought or habit (e.g., 'I'm too tired') that usually stops you when you try this?",
        "What is one thing the 'Future You' does differently every morning compared to the 'Current You'?",
        "When your obstacle happens, what micro-action will you take immediately?",
        "Why is this goal non-negotiable for you? What's really at stake?",
        "What is one tiny action you can do in 5 minutes TODAY to start?"
    ]
    
    var body: some View {
        ZStack {
            // Futuristic Background
            Color.black.ignoresSafeArea()
            
            // Animated gradient orbs
            GeometryReader { geo in
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.cyan.opacity(0.4), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 200
                        )
                    )
                    .frame(width: 400, height: 400)
                    .offset(x: -100, y: -100)
                    .blur(radius: 60)
                
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.purple.opacity(0.3), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 200
                        )
                    )
                    .frame(width: 300, height: 300)
                    .offset(x: geo.size.width - 100, y: geo.size.height - 200)
                    .blur(radius: 50)
            }
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                if !showingCompletion {
                    // Header
                    VStack(spacing: 10) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 40))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.cyan, .purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        Text("Strategic Architect")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.cyan, .blue],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                        
                        Text("Surgical Inquiry Protocol")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .tracking(2)
                    }
                    .padding(.top, 40)
                    
                    // Progress
                    VStack(spacing: 8) {
                        HStack {
                            ForEach(0..<questions.count, id: \.self) { index in
                                Circle()
                                    .fill(index < step ? Color.cyan : (index == step ? Color.cyan.opacity(0.5) : Color.gray.opacity(0.3)))
                                    .frame(width: 8, height: 8)
                                    .scaleEffect(index == step ? 1.3 : 1.0)
                                    .animation(.spring(response: 0.3), value: step)
                            }
                        }
                        
                        Text("PHASE \(step + 1) OF \(questions.count)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.cyan.opacity(0.7))
                            .tracking(3)
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    // Question Card
                    VStack(spacing: 24) {
                        Text(questions[step])
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(24)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(.ultraThinMaterial)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 24)
                                            .stroke(
                                                LinearGradient(
                                                    colors: [.cyan.opacity(0.5), .purple.opacity(0.3)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                ),
                                                lineWidth: 1
                                            )
                                    )
                            )
                            .opacity(animateQuestion ? 1 : 0)
                            .offset(y: animateQuestion ? 0 : 20)
                        
                        // Category Picker (only on first question)
                        if step == 0 {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("GOAL CATEGORY")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(.gray)
                                    .tracking(2)
                                
                                HStack(spacing: 10) {
                                    ForEach(GoalCategory.allCases, id: \.self) { cat in
                                        Button(action: { 
                                            HapticsManager.shared.buttonTap()
                                            selectedCategory = cat 
                                        }) {
                                            VStack(spacing: 6) {
                                                Image(systemName: cat.icon)
                                                    .font(.system(size: 20))
                                                Text(cat.rawValue)
                                                    .font(.system(size: 10, weight: .medium))
                                            }
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                            .background(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(selectedCategory == cat ? cat.color.opacity(0.3) : Color.white.opacity(0.05))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 12)
                                                            .stroke(selectedCategory == cat ? cat.color : Color.clear, lineWidth: 1)
                                                    )
                                            )
                                            .foregroundColor(selectedCategory == cat ? cat.color : .gray)
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Input Field
                        ZStack(alignment: .topLeading) {
                            if currentInput.isEmpty {
                                Text("Enter your response...")
                                    .foregroundColor(.gray.opacity(0.5))
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 8)
                            }
                            
                            TextEditor(text: $currentInput)
                                .scrollContentBackground(.hidden)
                                .background(Color.clear)
                                .foregroundColor(.white)
                        }
                        .frame(height: 100)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.cyan.opacity(currentInput.isEmpty ? 0.2 : 0.5), lineWidth: 1)
                                )
                        )
                        
                        // Next Button
                        Button(action: nextStep) {
                            HStack(spacing: 12) {
                                Text(step == questions.count - 1 ? "INITIALIZE STRATEGY" : "NEXT PHASE")
                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                                    .tracking(2)
                                Image(systemName: step == questions.count - 1 ? "checkmark.circle.fill" : "arrow.right")
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(
                                Group {
                                    if currentInput.isEmpty {
                                        Color.gray.opacity(0.3)
                                    } else {
                                        LinearGradient(
                                            colors: [.cyan, .blue],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    }
                                }
                            )
                            .foregroundColor(currentInput.isEmpty ? .gray : .black)
                            .cornerRadius(16)
                            .shadow(color: currentInput.isEmpty ? .clear : .cyan.opacity(0.4), radius: 15, y: 5)
                        }
                        .disabled(currentInput.isEmpty)
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer()
                    
                } else {
                    // Completion View
                    CompletionAnimationView {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                animateQuestion = true
            }
        }
    }
    
    func nextStep() {
        guard !currentInput.isEmpty else { return }
        HapticsManager.shared.buttonTap()
        
        answers.append(currentInput)
        currentInput = ""
        
        if step < questions.count - 1 {
            animateQuestion = false
            withAnimation(.spring(response: 0.3)) {
                step += 1
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.easeOut(duration: 0.4)) {
                    animateQuestion = true
                }
            }
        } else {
            createGoal()
            HapticsManager.shared.milestoneAchieved()
            withAnimation(.spring(response: 0.5)) {
                showingCompletion = true
            }
        }
    }
    
    func createGoal() {
        let targetDate = Calendar.current.date(byAdding: .month, value: 3, to: Date()) ?? Date()
        let goal = Goal(
            title: answers[0],
            category: selectedCategory,
            targetDate: targetDate,
            answers: answers
        )
        
        // Generate 3 milestones with weekly objectives
        let milestoneNames = [
            "Foundation Phase",
            "Acceleration Phase",
            "Mastery Phase"
        ]
        
        for (index, name) in milestoneNames.enumerated() {
            let milestone = Milestone(title: name, targetWeek: (index + 1) * 4)
            
            // Add 4 weekly objectives per milestone
            for week in 1...4 {
                let objective = WeeklyObjective(
                    title: "Week \(index * 4 + week) Objective",
                    weekNumber: index * 4 + week
                )
                milestone.weeklyObjectives.append(objective)
            }
            
            goal.milestones.append(milestone)
        }
        
        // Generate initial daily task based on their micro-action answer
        let firstTask = DailyTask(
            title: "First Step",
            mva: answers.last ?? "Take one small action",
            scheduledDate: Date(),
            xpReward: 15
        )
        goal.dailyTasks.append(firstTask)
        
        modelContext.insert(goal)
        try? modelContext.save()
        
        // Schedule notifications
        NotificationManager.shared.requestPermission()
        NotificationManager.shared.scheduleMorningInspiration(goal: goal)
        NotificationManager.shared.scheduleMidDayNudge(goal: goal)
        NotificationManager.shared.scheduleEveningAudit(goal: goal, whyAnswer: goal.whyAnswer)
    }
}

// MARK: - Completion Animation View
struct CompletionAnimationView: View {
    let onComplete: () -> Void
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var ringScale: CGFloat = 0.8
    @State private var ringOpacity: Double = 0
    
    var body: some View {
        VStack(spacing: 40) {
            ZStack {
                // Animated rings
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(Color.cyan.opacity(0.3), lineWidth: 2)
                        .frame(width: 150 + CGFloat(i * 40), height: 150 + CGFloat(i * 40))
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)
                        .animation(
                            .easeOut(duration: 1.0).delay(Double(i) * 0.15),
                            value: ringScale
                        )
                }
                
                // Checkmark
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 100))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .blue],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .scaleEffect(scale)
                    .opacity(opacity)
            }
            
            VStack(spacing: 12) {
                Text("STRATEGY INITIALIZED")
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan)
                    .tracking(3)
                    .opacity(opacity)
                
                Text("Your blueprint has been architected.\nThe future begins now.")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .opacity(opacity)
            }
            
            Button(action: onComplete) {
                Text("BEGIN MISSION")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(
                            colors: [.cyan, .blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundColor(.black)
                    .cornerRadius(16)
            }
            .padding(.horizontal, 40)
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                scale = 1.0
                opacity = 1.0
            }
            withAnimation(.easeOut(duration: 1.2)) {
                ringScale = 1.3
                ringOpacity = 0.5
            }
        }
    }
}

// MARK: - Main App
@main
struct ArchitectApp: App {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    
    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                ContentView()
            } else {
                OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
            }
        }
        .modelContainer(for: [Goal.self, Milestone.self, WeeklyObjective.self, DailyTask.self])
    }
}

// MARK: - Content View (Main Dashboard)
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Goal.createdDate, order: .reverse) private var goals: [Goal]
    @State private var showingArchitect = false
    @State private var showingSettings = false
    @State private var selectedGoal: Goal?
    @State private var themeManager = ThemeManager.shared
    @State private var liveActivityManager = LiveActivityManager.shared
    
    var activeGoals: [Goal] {
        goals.filter { $0.isActive }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Dynamic background based on shadow mode
                Color.black.ignoresSafeArea()
                
                if themeManager.isInShadowMode {
                    // Shadow mode glitch effect
                    ShadowModeBackground(intensity: themeManager.glitchIntensity)
                } else {
                    // Normal vibrant background
                    GeometryReader { geo in
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [themeManager.accentColor.opacity(0.2), .clear],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: 300
                                )
                            )
                            .frame(width: 500, height: 500)
                            .offset(x: -100, y: -50)
                            .blur(radius: 80)
                    }
                    .ignoresSafeArea()
                }
                
                if activeGoals.isEmpty {
                    EmptyStateView(showingArchitect: $showingArchitect)
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Shadow Mode Warning
                            if themeManager.isInShadowMode {
                                ShadowModeWarning(missedDays: themeManager.missedDays)
                            }
                            
                            // Live Activity Status
                            if liveActivityManager.isActivityActive {
                                LiveActivityStatusBanner()
                            }
                            
                            // Stats Header
                            StatsHeaderView(goals: activeGoals)
                            
                            // Goals List
                            ForEach(activeGoals) { goal in
                                NavigationLink(value: goal) {
                                    GoalCard(goal: goal, themeManager: themeManager)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Command Center")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { 
                        HapticsManager.shared.buttonTap()
                        showingSettings = true 
                    }) {
                        Image(systemName: "gearshape.fill")
                            .font(.title3)
                            .foregroundColor(.gray)
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { 
                        HapticsManager.shared.buttonTap()
                        showingArchitect = true 
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [themeManager.accentColor, .blue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                }
            }
            .sheet(isPresented: $showingArchitect) {
                GoalArchitectView()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .navigationDestination(for: Goal.self) { goal in
                GoalDetailView(goal: goal)
            }
            .onAppear {
                if let firstGoal = activeGoals.first {
                    themeManager.updateShadowMode(for: firstGoal)
                }
                // Request notification permission on first launch
                NotificationManager.shared.requestPermission()
            }
        }
        .preferredColorScheme(.dark)
        .saturation(themeManager.saturation)
        .brightness(themeManager.brightness)
    }
}

// MARK: - Live Activity Status Banner
struct LiveActivityStatusBanner: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "capsule.fill")
                .font(.title3)
                .foregroundColor(.purple)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("LIVE ACTIVITY RUNNING")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.purple)
                    .tracking(1)
                
                Text("Your goal is pinned to Dynamic Island")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            Button(action: {
                LiveActivityManager.shared.endActivity()
                HapticsManager.shared.buttonTap()
            }) {
                Text("END")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.red)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.2))
                    .cornerRadius(8)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.purple.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Shadow Mode Background
struct ShadowModeBackground: View {
    let intensity: Double
    @State private var glitchOffset: CGFloat = 0
    
    var body: some View {
        ZStack {
            // Static noise effect
            Rectangle()
                .fill(Color.gray.opacity(intensity * 0.1))
                .overlay(
                    GeometryReader { geo in
                        ForEach(0..<20, id: \.self) { _ in
                            Rectangle()
                                .fill(Color.red.opacity(0.1 * intensity))
                                .frame(width: CGFloat.random(in: 1...3), height: geo.size.height)
                                .offset(x: CGFloat.random(in: 0...geo.size.width))
                        }
                    }
                )
            
            // Glitch lines
            VStack(spacing: 0) {
                ForEach(0..<50, id: \.self) { i in
                    Rectangle()
                        .fill(Color.white.opacity(Double.random(in: 0...0.03) * intensity))
                        .frame(height: CGFloat.random(in: 1...3))
                        .offset(x: i % 5 == 0 ? glitchOffset : 0)
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 0.1).repeatForever(autoreverses: true)) {
                glitchOffset = CGFloat.random(in: -5...5)
            }
        }
    }
}

// MARK: - Shadow Mode Warning
struct ShadowModeWarning: View {
    let missedDays: Int
    @State private var pulse = false
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundColor(.orange)
                .scaleEffect(pulse ? 1.1 : 1.0)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("SHADOW MODE ACTIVE")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(.orange)
                
                Text("Your future is becoming unstable. \(missedDays) day\(missedDays == 1 ? "" : "s") without progress.")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.orange.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.orange.opacity(0.3), lineWidth: 1)
                )
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Empty State View
struct EmptyStateView: View {
    @Binding var showingArchitect: Bool
    @State private var animate = false
    
    var body: some View {
        VStack(spacing: 30) {
            ZStack {
                // Animated circles
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
                        .frame(width: CGFloat(120 + i * 40), height: CGFloat(120 + i * 40))
                        .scaleEffect(animate ? 1.1 : 0.9)
                        .animation(
                            .easeInOut(duration: 2).repeatForever(autoreverses: true).delay(Double(i) * 0.3),
                            value: animate
                        )
                }
                
                Image(systemName: "target")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.cyan, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            
            VStack(spacing: 12) {
                Text("No Active Strategy")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Initialize your first mission to begin\nyour transformation journey")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            
            Button(action: { 
                HapticsManager.shared.buttonTap()
                showingArchitect = true 
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill")
                    Text("INITIALIZE STRATEGY")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .tracking(2)
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 18)
                .background(
                    LinearGradient(
                        colors: [.cyan, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundColor(.black)
                .cornerRadius(16)
                .shadow(color: .cyan.opacity(0.4), radius: 20, y: 10)
            }
        }
        .padding()
        .onAppear { animate = true }
    }
}

// MARK: - Stats Header View
struct StatsHeaderView: View {
    let goals: [Goal]
    
    var totalXP: Int {
        goals.reduce(0) { $0 + $1.xpPoints }
    }
    
    var currentStreak: Int {
        goals.map { $0.streakDays }.max() ?? 0
    }
    
    var overallProgress: Double {
        guard !goals.isEmpty else { return 0 }
        return goals.reduce(0.0) { $0 + $1.progress } / Double(goals.count)
    }
    
    var body: some View {
        HStack(spacing: 16) {
            StatBox(icon: "flame.fill", value: "\(currentStreak)", label: "STREAK", color: .orange)
            StatBox(icon: "star.fill", value: "\(totalXP)", label: "XP", color: .yellow)
            StatBox(icon: "chart.line.uptrend.xyaxis", value: "\(Int(overallProgress * 100))%", label: "PROGRESS", color: .cyan)
        }
    }
}

struct StatBox: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            
            Text(label)
                .font(.system(size: 8, weight: .medium, design: .monospaced))
                .foregroundColor(.gray)
                .tracking(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Goal Card Component
struct GoalCard: View {
    let goal: Goal
    let themeManager: ThemeManager
    @State private var appear = false
    
    var daysRemaining: Int {
        Calendar.current.dateComponents([.day], from: Date(), to: goal.targetDate).day ?? 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: goal.category.icon)
                            .font(.caption)
                            .foregroundColor(goal.category.color)
                        
                        Text(goal.category.rawValue.uppercased())
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(goal.category.color)
                            .tracking(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(goal.category.color.opacity(0.15))
                    .cornerRadius(8)
                    
                    Text(goal.title)
                        .font(.headline)
                        .foregroundColor(.white)
                        .lineLimit(2)
                }
                
                Spacer()
                
                // Progress Ring
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 6)
                        .frame(width: 60, height: 60)
                    
                    Circle()
                        .trim(from: 0, to: goal.progress)
                        .stroke(
                            LinearGradient(
                                colors: [themeManager.accentColor, .blue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(-90))
                    
                    VStack(spacing: 0) {
                        Text("\(Int(goal.progress * 100))")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("%")
                            .font(.system(size: 10))
                            .foregroundColor(.gray)
                    }
                }
            }
            
            // Streak and Days
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(goal.streakDays > 0 ? .orange : .gray)
                    Text("\(goal.streakDays) day streak")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .foregroundColor(daysRemaining < 14 ? .orange : .gray)
                    Text("\(daysRemaining) days left")
                        .font(.caption)
                        .foregroundColor(daysRemaining < 14 ? .orange : .gray)
                }
            }
            
            // Today's task preview
            if let todayTask = goal.dailyTasks.first(where: { !$0.isCompleted }) {
                HStack(spacing: 12) {
                    Circle()
                        .stroke(themeManager.accentColor, lineWidth: 2)
                        .frame(width: 20, height: 20)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("TODAY'S MVA")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundColor(themeManager.accentColor)
                            .tracking(1)
                        Text(todayTask.mva)
                            .font(.caption)
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(12)
                .background(Color.white.opacity(0.05))
                .cornerRadius(10)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.3), radius: 20, y: 10)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(
                    LinearGradient(
                        colors: [themeManager.accentColor.opacity(0.4), .blue.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .scaleEffect(appear ? 1 : 0.95)
        .opacity(appear ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                appear = true
            }
        }
    }
}

// MARK: - Goal Detail View
struct GoalDetailView: View {
    @Bindable var goal: Goal
    @Environment(\.modelContext) private var modelContext
    @State private var showingAddTask = false
    @State private var showingDailyCheckIn = false
    @State private var selectedTask: DailyTask?
    @State private var showingProofOfWork = false
    @State private var liveActivityManager = LiveActivityManager.shared
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Header with progress
                    GoalDetailHeader(goal: goal)
                    
                    // Live Activity Control
                    LiveActivityControlCard(goal: goal, liveActivityManager: liveActivityManager)
                    
                    // Daily Check-In Card
                    DailyCheckInCard(goal: goal, showingCheckIn: $showingDailyCheckIn)
                    
                    // Milestones Section
                    MilestonesSection(goal: goal)
                    
                    // Tasks Section
                    TasksSection(
                        goal: goal,
                        showingAddTask: $showingAddTask,
                        selectedTask: $selectedTask,
                        showingProofOfWork: $showingProofOfWork
                    )
                    
                    // Answers Section (Debug/Motivation)
                    AnswersSection(goal: goal)
                }
                .padding()
            }
        }
        .navigationTitle(goal.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingAddTask) {
            AddTaskSheet(goal: goal)
        }
        .sheet(isPresented: $showingDailyCheckIn) {
            DailyCheckInView(goal: goal)
        }
        .sheet(item: $selectedTask) { task in
            ProofOfWorkSheet(task: task, goal: goal)
        }
    }
}

// MARK: - Live Activity Control Card
struct LiveActivityControlCard: View {
    let goal: Goal
    var liveActivityManager: LiveActivityManager
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "capsule.fill")
                    .font(.title2)
                    .foregroundColor(.purple)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("DYNAMIC ISLAND")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.purple)
                        .tracking(2)
                    
                    Text(liveActivityManager.isActivityActive ? "Activity is running" : "Pin goal to your screen")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Spacer()
            }
            
            Button(action: {
                HapticsManager.shared.buttonTap()
                if liveActivityManager.isActivityActive {
                    liveActivityManager.endActivity()
                } else {
                    liveActivityManager.startActivity(for: goal)
                }
            }) {
                HStack {
                    Image(systemName: liveActivityManager.isActivityActive ? "stop.fill" : "play.fill")
                    Text(liveActivityManager.isActivityActive ? "END MISSION TRACKING" : "START MISSION TRACKING")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(1)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background {
                    if liveActivityManager.isActivityActive {
                        Color.red.opacity(0.8)
                    } else {
                        LinearGradient(colors: [.purple, .blue], startPoint: .leading, endPoint: .trailing)
                    }
                }
                .foregroundColor(.white)
                .cornerRadius(12)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Goal Detail Header
struct GoalDetailHeader: View {
    let goal: Goal
    
    var body: some View {
        VStack(spacing: 20) {
            // Large Progress Ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 12)
                    .frame(width: 150, height: 150)
                
                Circle()
                    .trim(from: 0, to: goal.progress)
                    .stroke(
                        LinearGradient(
                            colors: [.cyan, .blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6), value: goal.progress)
                
                VStack(spacing: 4) {
                    Text("\(Int(goal.progress * 100))%")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text("COMPLETE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.gray)
                        .tracking(2)
                }
            }
            
            // Stats Row
            HStack(spacing: 30) {
                VStack(spacing: 4) {
                    Text("\(goal.streakDays)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.orange)
                    Text("DAY STREAK")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundColor(.gray)
                }
                
                VStack(spacing: 4) {
                    Text("\(goal.xpPoints)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.yellow)
                    Text("XP EARNED")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundColor(.gray)
                }
                
                VStack(spacing: 4) {
                    let completed = goal.dailyTasks.filter { $0.isCompleted }.count
                    Text("\(completed)/\(goal.dailyTasks.count)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.cyan)
                    Text("TASKS DONE")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(.vertical)
    }
}

// MARK: - Daily Check-In Card
struct DailyCheckInCard: View {
    let goal: Goal
    @Binding var showingCheckIn: Bool
    
    var todaysQuestion: DailyQuestion {
        DailyQuestion.questionForToday()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: todaysQuestion.icon)
                    .font(.title2)
                    .foregroundColor(.cyan)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("DAILY CHECK-IN")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.cyan)
                        .tracking(2)
                    
                    Text(todaysQuestion.text)
                        .font(.subheadline)
                        .foregroundColor(.white)
                        .lineLimit(2)
                }
            }
            
            Button(action: { 
                HapticsManager.shared.buttonTap()
                showingCheckIn = true 
            }) {
                Text("RESPOND")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(
                            colors: [.cyan, .blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundColor(.black)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.cyan.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Milestones Section
struct MilestonesSection: View {
    let goal: Goal
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("MILESTONES")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)
                .tracking(2)
            
            ForEach(goal.milestones) { milestone in
                MilestoneRow(milestone: milestone)
            }
        }
    }
}

struct MilestoneRow: View {
    let milestone: Milestone
    
    var completedObjectives: Int {
        milestone.weeklyObjectives.filter { $0.isCompleted }.count
    }
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(milestone.isCompleted ? Color.green : Color.gray.opacity(0.3), lineWidth: 2)
                    .frame(width: 36, height: 36)
                
                if milestone.isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.green)
                } else {
                    Text("\(completedObjectives)/\(milestone.weeklyObjectives.count)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(milestone.title)
                    .font(.headline)
                    .foregroundColor(milestone.isCompleted ? .green : .white)
                
                Text("Week \(milestone.targetWeek)")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            if milestone.isCompleted {
                Image(systemName: "flag.fill")
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
    }
}

// MARK: - Tasks Section
struct TasksSection: View {
    @Bindable var goal: Goal
    @Binding var showingAddTask: Bool
    @Binding var selectedTask: DailyTask?
    @Binding var showingProofOfWork: Bool
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("TODAY'S MISSIONS")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(.gray)
                    .tracking(2)
                
                Spacer()
                
                Button(action: { 
                    HapticsManager.shared.buttonTap()
                    showingAddTask = true 
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.cyan)
                }
            }
            
            if goal.dailyTasks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.dashed")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    
                    Text("No tasks yet")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                    
                    Button(action: { showingAddTask = true }) {
                        Text("Add First Task")
                            .font(.caption)
                            .foregroundColor(.cyan)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            } else {
                ForEach(goal.dailyTasks.sorted(by: { !$0.isCompleted && $1.isCompleted })) { task in
                    TaskRow(task: task, goal: goal) {
                        selectedTask = task
                    }
                }
            }
        }
    }
}

struct TaskRow: View {
    @Bindable var task: DailyTask
    @Bindable var goal: Goal
    let onProofRequired: () -> Void
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        HStack(spacing: 16) {
            // Completion button
            Button(action: toggleTask) {
                ZStack {
                    Circle()
                        .stroke(task.isCompleted ? Color.green : Color.cyan.opacity(0.5), lineWidth: 2)
                        .frame(width: 28, height: 28)
                    
                    if task.isCompleted {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 20, height: 20)
                        
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(task.isCompleted ? .gray : .white)
                    .strikethrough(task.isCompleted)
                
                Text(task.mva)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Proof of work indicator
            if task.isCompleted {
                if task.proofOfWorkImage != nil {
                    Image(systemName: "camera.fill.badge.checkmark")
                        .foregroundColor(.green)
                } else {
                    Button(action: onProofRequired) {
                        Text("ADD PROOF")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundColor(.orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.2))
                            .cornerRadius(6)
                    }
                }
            } else {
                Text("+\(task.xpReward) XP")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.cyan)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(task.isCompleted ? Color.green.opacity(0.1) : Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(task.isCompleted ? Color.green.opacity(0.3) : Color.clear, lineWidth: 1)
                )
        )
    }
    
    func toggleTask() {
        if !task.isCompleted {
            task.isCompleted = true
            task.completedDate = Date()
            goal.xpPoints += task.xpReward
            goal.updateStreak()
            goal.updateProgress()
            
            HapticsManager.shared.taskCompleted()
            ThemeManager.shared.updateShadowMode(for: goal)
            
            try? modelContext.save()
        }
    }
}

// MARK: - Answers Section
struct AnswersSection: View {
    let goal: Goal
    @State private var isExpanded = false
    
    let questionLabels = [
        "Your Goal",
        "Success Vision",
        "Internal Obstacle",
        "Future Self Habit",
        "If-Then Plan",
        "Your Why",
        "First Micro-Action"
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Text("YOUR BLUEPRINT")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(.gray)
                        .tracking(2)
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.gray)
                }
            }
            
            if isExpanded {
                ForEach(Array(goal.answers.enumerated()), id: \.offset) { index, answer in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(index < questionLabels.count ? questionLabels[index].uppercased() : "ANSWER \(index + 1)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.cyan)
                            .tracking(1)
                        
                        Text(answer)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                }
            }
        }
    }
}

// MARK: - Add Task Sheet
struct AddTaskSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    let goal: Goal
    
    @State private var taskTitle = ""
    @State private var mva = ""
    @State private var xpReward = 10
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("TASK TITLE")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                            .tracking(2)
                        
                        TextField("What needs to be done?", text: $taskTitle)
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("MINIMUM VIABLE ACTION")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                            .tracking(2)
                        
                        Text("Make it so easy you can't fail")
                            .font(.caption)
                            .foregroundColor(.cyan.opacity(0.7))
                        
                        TextField("e.g., 'Write 1 sentence'", text: $mva)
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("XP REWARD: \(xpReward)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                            .tracking(2)
                        
                        Slider(value: Binding(
                            get: { Double(xpReward) },
                            set: { xpReward = Int($0) }
                        ), in: 5...50, step: 5)
                        .tint(.cyan)
                    }
                    
                    Spacer()
                    
                    Button(action: createTask) {
                        Text("CREATE MISSION")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .tracking(2)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background {
                                if taskTitle.isEmpty || mva.isEmpty {
                                    Color.gray.opacity(0.3)
                                } else {
                                    LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing)
                                }
                            }
                            .foregroundColor(taskTitle.isEmpty || mva.isEmpty ? .gray : .black)
                            .cornerRadius(16)
                    }
                    .disabled(taskTitle.isEmpty || mva.isEmpty)
                }
                .padding()
            }
            .navigationTitle("New Mission")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    func createTask() {
        let task = DailyTask(
            title: taskTitle,
            mva: mva,
            scheduledDate: Date(),
            xpReward: xpReward
        )
        goal.dailyTasks.append(task)
        try? modelContext.save()
        
        HapticsManager.shared.buttonTap()
        dismiss()
    }
}

// MARK: - Daily Check-In View
struct DailyCheckInView: View {
    @Environment(\.dismiss) private var dismiss
    let goal: Goal
    
    @State private var response = ""
    
    var todaysQuestion: DailyQuestion {
        DailyQuestion.questionForToday()
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Question
                    VStack(spacing: 16) {
                        Image(systemName: todaysQuestion.icon)
                            .font(.system(size: 50))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.cyan, .blue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        Text(todaysQuestion.text)
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    
                    // Response
                    ZStack(alignment: .topLeading) {
                        if response.isEmpty {
                            Text("Reflect deeply...")
                                .foregroundColor(.gray.opacity(0.5))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 8)
                        }
                        
                        TextEditor(text: $response)
                            .scrollContentBackground(.hidden)
                            .background(Color.clear)
                            .foregroundColor(.white)
                    }
                    .frame(height: 150)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.05))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.cyan.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .padding(.horizontal)
                    
                    Spacer()
                    
                    // Submit
                    Button(action: {
                        HapticsManager.shared.taskCompleted()
                        dismiss()
                    }) {
                        Text("COMMIT TO TODAY")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .tracking(2)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(
                                LinearGradient(
                                    colors: response.isEmpty ? [.gray] : [.cyan, .blue],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .foregroundColor(response.isEmpty ? .gray : .black)
                            .cornerRadius(16)
                    }
                    .disabled(response.isEmpty)
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Daily Check-In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Skip") { dismiss() }
                        .foregroundColor(.gray)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Proof of Work Sheet
struct ProofOfWorkSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var task: DailyTask
    let goal: Goal
    
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    @State private var isValidating = false
    @State private var validationMessage = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 60))
                            .foregroundColor(.cyan)
                        
                        Text("PROOF OF WORK")
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .tracking(3)
                        
                        Text("Show me the work. Upload evidence of your progress.")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    
                    // Task Info
                    VStack(alignment: .leading, spacing: 8) {
                        Text("VALIDATING TASK")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.gray)
                            .tracking(2)
                        
                        Text(task.title)
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Text(task.mva)
                            .font(.caption)
                            .foregroundColor(.cyan)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Photo Picker
                    if let imageData = selectedImageData,
                       let uiImage = UIImage(data: imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.green, lineWidth: 2)
                            )
                            .padding(.horizontal)
                    } else {
                        PhotosPicker(
                            selection: $selectedItem,
                            matching: .images,
                            photoLibrary: .shared()
                        ) {
                            VStack(spacing: 16) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 40))
                                    .foregroundColor(.cyan)
                                
                                Text("TAP TO SELECT PHOTO")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(.cyan)
                                    .tracking(2)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 150)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.cyan.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [10]))
                            )
                        }
                        .padding(.horizontal)
                    }
                    
                    // Validation Message
                    if !validationMessage.isEmpty {
                        Text(validationMessage)
                            .font(.subheadline)
                            .foregroundColor(.green)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(12)
                            .padding(.horizontal)
                    }
                    
                    Spacer()
                    
                    // Submit Button
                    Button(action: validateProof) {
                        HStack {
                            if isValidating {
                                ProgressView()
                                    .tint(.black)
                            } else {
                                Text("VALIDATE PROOF")
                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                                    .tracking(2)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background {
                            if selectedImageData == nil {
                                Color.gray.opacity(0.3)
                            } else {
                                LinearGradient(colors: [.green, .cyan], startPoint: .leading, endPoint: .trailing)
                            }
                        }
                        .foregroundColor(selectedImageData == nil ? .gray : .black)
                        .cornerRadius(16)
                    }
                    .disabled(selectedImageData == nil || isValidating)
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Proof of Work")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.gray)
                }
            }
            .onChange(of: selectedItem) { _, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self) {
                        selectedImageData = data
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
    
    func validateProof() {
        guard let imageData = selectedImageData else { return }
        
        isValidating = true
        
        // Simulate AI validation (in real app, send to Vision API)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            isValidating = false
            
            // Save the proof
            task.proofOfWorkImage = imageData
            try? modelContext.save()
            
            validationMessage = "✓ Progress validated. +\(task.xpReward) XP to your \(goal.category.rawValue) Metric."
            
            HapticsManager.shared.proofValidated()
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                dismiss()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Goal.self], inMemory: true)
}
