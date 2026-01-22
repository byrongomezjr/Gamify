//
//  OnboardingView.swift
//  Gamify
//
//  Created by Byron Gomez Jr on 1/12/26.
//

import SwiftUI

// MARK: - Onboarding Page Model
struct OnboardingPage: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let subtitle: String
    let description: String
    let gradient: [Color]
}

// MARK: - Onboarding View
struct OnboardingView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var currentPage = 0
    @State private var animateIcon = false
    
    let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "brain.head.profile",
            title: "Strategic Architect",
            subtitle: "YOUR MIND, UPGRADED",
            description: "This isn't just another goal app. We use Surgical Inquiry to map your subconscious and create a bulletproof strategy.",
            gradient: [.cyan, .blue]
        ),
        OnboardingPage(
            icon: "target",
            title: "Reverse Engineering",
            subtitle: "GOALS → MILESTONES → DAILY ACTIONS",
            description: "Every big goal gets broken into tasks so small they're impossible to fail. Minimum Viable Actions make progress inevitable.",
            gradient: [.purple, .pink]
        ),
        OnboardingPage(
            icon: "camera.viewfinder",
            title: "Proof of Work",
            subtitle: "SHOW ME, DON'T TELL ME",
            description: "No more empty checkboxes. Upload photo evidence of your progress. The AI validates your work.",
            gradient: [.green, .teal]
        ),
        OnboardingPage(
            icon: "exclamationmark.triangle.fill",
            title: "Shadow Mode",
            subtitle: "YOUR FUTURE IS AT STAKE",
            description: "Fall behind, and watch your interface glitch and fade. Your app reflects the stability of your future self.",
            gradient: [.orange, .red]
        ),
        OnboardingPage(
            icon: "bolt.fill",
            title: "Dynamic Island",
            subtitle: "ALWAYS WATCHING",
            description: "Your mission lives at the top of your screen. Escape is not an option. Your goal follows you everywhere.",
            gradient: [.cyan, .purple]
        )
    ]
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            // Background gradient based on current page
            LinearGradient(
                colors: [pages[currentPage].gradient[0].opacity(0.3), .clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.5), value: currentPage)
            
            VStack(spacing: 0) {
                // Skip button
                HStack {
                    Spacer()
                    
                    if currentPage < pages.count - 1 {
                        Button(action: skipToEnd) {
                            Text("SKIP")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.gray)
                                .tracking(2)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 20)
                
                Spacer()
                
                // Content
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                        OnboardingPageView(page: page, animateIcon: animateIcon)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                
                Spacer()
                
                // Page indicators
                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Circle()
                            .fill(index == currentPage ? pages[currentPage].gradient[0] : Color.gray.opacity(0.3))
                            .frame(width: index == currentPage ? 24 : 8, height: 8)
                            .animation(.spring(response: 0.3), value: currentPage)
                    }
                }
                .padding(.bottom, 30)
                
                // Next / Get Started button
                Button(action: nextPage) {
                    HStack(spacing: 12) {
                        Text(currentPage == pages.count - 1 ? "BEGIN YOUR TRANSFORMATION" : "NEXT")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .tracking(2)
                        
                        Image(systemName: currentPage == pages.count - 1 ? "arrow.right.circle.fill" : "arrow.right")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        LinearGradient(
                            colors: pages[currentPage].gradient,
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundColor(.black)
                    .cornerRadius(16)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            animateIcon = true
        }
    }
    
    func nextPage() {
        HapticsManager.shared.buttonTap()
        
        if currentPage < pages.count - 1 {
            withAnimation(.spring(response: 0.4)) {
                currentPage += 1
            }
        } else {
            completeOnboarding()
        }
    }
    
    func skipToEnd() {
        HapticsManager.shared.buttonTap()
        withAnimation(.spring(response: 0.4)) {
            currentPage = pages.count - 1
        }
    }
    
    func completeOnboarding() {
        HapticsManager.shared.milestoneAchieved()
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        
        withAnimation(.spring(response: 0.5)) {
            hasCompletedOnboarding = true
        }
    }
}

// MARK: - Onboarding Page View
struct OnboardingPageView: View {
    let page: OnboardingPage
    let animateIcon: Bool
    
    @State private var iconScale: CGFloat = 0.5
    @State private var textOpacity: Double = 0
    
    var body: some View {
        VStack(spacing: 40) {
            // Animated Icon
            ZStack {
                // Pulsing rings
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: page.gradient.map { $0.opacity(0.3 - Double(i) * 0.1) },
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .frame(width: CGFloat(100 + i * 40), height: CGFloat(100 + i * 40))
                        .scaleEffect(animateIcon ? 1.1 : 0.9)
                        .animation(
                            .easeInOut(duration: 2).repeatForever(autoreverses: true).delay(Double(i) * 0.2),
                            value: animateIcon
                        )
                }
                
                // Icon
                Image(systemName: page.icon)
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: page.gradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .scaleEffect(iconScale)
            }
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    iconScale = 1.0
                }
            }
            
            // Text Content
            VStack(spacing: 16) {
                Text(page.subtitle)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(page.gradient[0])
                    .tracking(3)
                
                Text(page.title)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text(page.description)
                    .font(.body)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            .opacity(textOpacity)
            .onAppear {
                withAnimation(.easeOut(duration: 0.5).delay(0.2)) {
                    textOpacity = 1.0
                }
            }
        }
        .padding()
    }
}

// MARK: - Preview
#Preview {
    OnboardingView(hasCompletedOnboarding: .constant(false))
}
