//
//  SettingsView.swift
//  Gamify
//
//  Created by Byron Gomez Jr on 1/12/26.
//

import SwiftUI
import SwiftData

// MARK: - Settings View
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("morningNotificationHour") private var morningNotificationHour = 7
    @AppStorage("eveningNotificationHour") private var eveningNotificationHour = 20
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled = true
    @AppStorage("shadowModeEnabled") private var shadowModeEnabled = true
    @AppStorage("proofOfWorkRequired") private var proofOfWorkRequired = true
    
    @State private var showingResetAlert = false
    @State private var showingDeleteAlert = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Notifications Section
                        SettingsSection(title: "NOTIFICATIONS") {
                            SettingsToggle(
                                icon: "bell.fill",
                                title: "Enable Notifications",
                                subtitle: "Morning, mid-day, and evening reminders",
                                isOn: $notificationsEnabled,
                                color: .cyan
                            )
                            
                            if notificationsEnabled {
                                SettingsTimePicker(
                                    icon: "sunrise.fill",
                                    title: "Morning Inspiration",
                                    hour: $morningNotificationHour,
                                    color: .orange
                                )
                                
                                SettingsTimePicker(
                                    icon: "moon.fill",
                                    title: "Evening Audit",
                                    hour: $eveningNotificationHour,
                                    color: .purple
                                )
                            }
                        }
                        
                        // Experience Section
                        SettingsSection(title: "EXPERIENCE") {
                            SettingsToggle(
                                icon: "waveform",
                                title: "Haptic Feedback",
                                subtitle: "Feel your achievements",
                                isOn: $hapticFeedbackEnabled,
                                color: .green
                            )
                            
                            SettingsToggle(
                                icon: "exclamationmark.triangle.fill",
                                title: "Shadow Mode",
                                subtitle: "UI degrades when you fall behind",
                                isOn: $shadowModeEnabled,
                                color: .orange
                            )
                            
                            SettingsToggle(
                                icon: "camera.fill",
                                title: "Proof of Work Required",
                                subtitle: "Photo validation for completed tasks",
                                isOn: $proofOfWorkRequired,
                                color: .blue
                            )
                        }
                        
                        // Live Activity Section
                        SettingsSection(title: "DYNAMIC ISLAND") {
                            NavigationLink {
                                LiveActivitySettingsView()
                            } label: {
                                SettingsRow(
                                    icon: "capsule.fill",
                                    title: "Live Activity Settings",
                                    subtitle: "Configure Dynamic Island behavior",
                                    color: .purple
                                )
                            }
                        }
                        
                        // Data Section
                        SettingsSection(title: "DATA") {
                            Button(action: { showingResetAlert = true }) {
                                SettingsRow(
                                    icon: "arrow.counterclockwise",
                                    title: "Reset Shadow Mode",
                                    subtitle: "Clear missed days and restore UI",
                                    color: .cyan
                                )
                            }
                            
                            Button(action: { showingDeleteAlert = true }) {
                                SettingsRow(
                                    icon: "trash.fill",
                                    title: "Delete All Data",
                                    subtitle: "Remove all goals and progress",
                                    color: .red
                                )
                            }
                        }
                        
                        // About Section
                        SettingsSection(title: "ABOUT") {
                            SettingsRow(
                                icon: "info.circle.fill",
                                title: "Version",
                                subtitle: "1.0.0 (Build 1)",
                                color: .gray
                            )
                            
                            NavigationLink {
                                CreditsView()
                            } label: {
                                SettingsRow(
                                    icon: "heart.fill",
                                    title: "Credits & Inspiration",
                                    subtitle: "Atomic Habits, WOOP, and more",
                                    color: .pink
                                )
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        HapticsManager.shared.buttonTap()
                        dismiss()
                    }
                    .foregroundColor(.cyan)
                }
            }
            .alert("Reset Shadow Mode?", isPresented: $showingResetAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    ThemeManager.shared.resetShadow()
                    HapticsManager.shared.taskCompleted()
                }
            } message: {
                Text("This will restore your UI to its vibrant state and clear missed day counts.")
            }
            .alert("Delete All Data?", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete Everything", role: .destructive) {
                    deleteAllData()
                }
            } message: {
                Text("This action cannot be undone. All goals, tasks, and progress will be permanently deleted.")
            }
        }
        .preferredColorScheme(.dark)
    }
    
    func deleteAllData() {
        do {
            try modelContext.delete(model: Goal.self)
            try modelContext.delete(model: Milestone.self)
            try modelContext.delete(model: WeeklyObjective.self)
            try modelContext.delete(model: DailyTask.self)
            ThemeManager.shared.resetShadow()
            HapticsManager.shared.warning()
        } catch {
            print("Error deleting data: \(error)")
        }
    }
}

// MARK: - Settings Section
struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(.gray)
                .tracking(2)
            
            VStack(spacing: 1) {
                content
            }
            .background(Color.white.opacity(0.05))
            .cornerRadius(16)
        }
    }
}

// MARK: - Settings Toggle
struct SettingsToggle: View {
    let icon: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    let color: Color
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            Toggle("", isOn: $isOn)
                .tint(color)
        }
        .padding()
    }
}

// MARK: - Settings Time Picker
struct SettingsTimePicker: View {
    let icon: String
    let title: String
    @Binding var hour: Int
    let color: Color
    
    var timeString: String {
        let period = hour >= 12 ? "PM" : "AM"
        let displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour)
        return "\(displayHour):00 \(period)"
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 32)
            
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.white)
            
            Spacer()
            
            Menu {
                ForEach(5..<23, id: \.self) { h in
                    Button(action: { hour = h }) {
                        let period = h >= 12 ? "PM" : "AM"
                        let displayHour = h == 0 ? 12 : (h > 12 ? h - 12 : h)
                        Text("\(displayHour):00 \(period)")
                    }
                }
            } label: {
                Text(timeString)
                    .font(.subheadline)
                    .foregroundColor(color)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(color.opacity(0.2))
                    .cornerRadius(8)
            }
        }
        .padding()
    }
}

// MARK: - Settings Row
struct SettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding()
    }
}

// MARK: - Live Activity Settings View
struct LiveActivitySettingsView: View {
    @AppStorage("liveActivityAutoStart") private var autoStartLiveActivity = true
    @AppStorage("liveActivityUrgencyLevel") private var urgencyLevel = 2
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Info Card
                    VStack(spacing: 12) {
                        Image(systemName: "capsule.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.purple)
                        
                        Text("Dynamic Island keeps your goal visible at all times, creating constant awareness and urgency.")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(16)
                    
                    SettingsSection(title: "BEHAVIOR") {
                        SettingsToggle(
                            icon: "play.fill",
                            title: "Auto-Start Activity",
                            subtitle: "Start Live Activity when mission begins",
                            isOn: $autoStartLiveActivity,
                            color: .green
                        )
                    }
                    
                    SettingsSection(title: "URGENCY LEVEL") {
                        VStack(spacing: 16) {
                            HStack {
                                Text("Message Intensity")
                                    .font(.subheadline)
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                Text(urgencyLevelText)
                                    .font(.caption)
                                    .foregroundColor(urgencyLevelColor)
                            }
                            
                            Slider(value: Binding(
                                get: { Double(urgencyLevel) },
                                set: { urgencyLevel = Int($0) }
                            ), in: 1...3, step: 1)
                            .tint(urgencyLevelColor)
                            
                            HStack {
                                Text("Gentle")
                                    .font(.caption2)
                                    .foregroundColor(.gray)
                                Spacer()
                                Text("Intense")
                                    .font(.caption2)
                                    .foregroundColor(.gray)
                            }
                        }
                        .padding()
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Dynamic Island")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    var urgencyLevelText: String {
        switch urgencyLevel {
        case 1: return "Gentle"
        case 2: return "Moderate"
        case 3: return "Intense"
        default: return "Moderate"
        }
    }
    
    var urgencyLevelColor: Color {
        switch urgencyLevel {
        case 1: return .green
        case 2: return .orange
        case 3: return .red
        default: return .orange
        }
    }
}

// MARK: - Credits View
struct CreditsView: View {
    let inspirations = [
        ("Atomic Habits", "James Clear", "Building habits through tiny changes"),
        ("WOOP Method", "Gabriele Oettingen", "Wish, Outcome, Obstacle, Plan"),
        ("The 5 Second Rule", "Mel Robbins", "Overcoming hesitation"),
        ("Deep Work", "Cal Newport", "Focused success in a distracted world"),
        ("Indistractable", "Nir Eyal", "Mastering attention and time")
    ]
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 50))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.cyan, .purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        Text("Built on Giants")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("This app combines proven psychological principles with cutting-edge technology.")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    
                    // Inspirations
                    ForEach(inspirations, id: \.0) { title, author, description in
                        HStack(spacing: 16) {
                            Image(systemName: "book.fill")
                                .font(.title2)
                                .foregroundColor(.cyan)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(title)
                                    .font(.headline)
                                    .foregroundColor(.white)
                                
                                Text("by \(author)")
                                    .font(.caption)
                                    .foregroundColor(.cyan)
                                
                                Text(description)
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            
                            Spacer()
                        }
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(12)
                    }
                    
                    // Footer
                    VStack(spacing: 8) {
                        Text("Made with ❤️")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                        
                        Text("Byron Gomez Jr")
                            .font(.caption)
                            .foregroundColor(.cyan)
                    }
                    .padding(.top, 20)
                }
                .padding()
            }
        }
        .navigationTitle("Credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    SettingsView()
}
