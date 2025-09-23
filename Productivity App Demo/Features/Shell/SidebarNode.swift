//
//  SidebarNode.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 10/1/25.
//
import SwiftUI

enum Destination: Hashable {
    // Work Dashboard
    case dashboardHome
    case dashDailyNote
    case dashProjects
    case dashCal
    case dashReview
    case dashDocumentation

    // Personal
    case personalHome
    case personalEventsReminder
    case personalBuyingList
    case personalTripPlanning
    case personalOutfitPhotogrphy

    // Personal Finance
    case personalFinanceHome
    case personalFinanceInvesting
    case personalFinanceTax
    case personalFinanceHousing
    
    // Cheryl Outfit Management
    case cherylOutfitHome
    case outfitWishList
    case outfitBuilder
    case outfitWardrobe
    case outfitInspirations

    
    // Notes
    case notesHome
    case notesInbox
    case notesWork
    case notesIdeas

    // Music
    case musicHome
    case musicPracticeLog
    case musicCounterpointStudy
    case musicMusicForms
    case musicHarmonyStudy
    case musicCompositionalAnalysis

    // Settings
    case settingsHome
    case settingsGeneral
    case settingsIntegrations
    case settingsAdvanced
}

struct SidebarNode: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let systemImage: String
    let destination: Destination
    var children: [SidebarNode]? = nil
}

// definition of left side bar tree structure
extension SidebarNode {
    static let rootItems: [SidebarNode] = [
        SidebarNode(
            title: "Work Dashboard",
            systemImage: "rectangle.grid.2x2",
            destination: .dashboardHome,
            children: [
                SidebarNode(title: "Daily Note", systemImage: "rectangle.grid.1x2", destination: .dashDailyNote),
                SidebarNode(title: "Projects", systemImage: "rectangle.grid.1x2", destination: .dashProjects),
                SidebarNode(title: "Agenda & Reminders", systemImage: "chart.bar", destination: .dashCal),
                SidebarNode(title: "Review", systemImage: "bolt", destination: .dashReview),
                SidebarNode(title: "Documentation", systemImage: "bolt", destination: .dashDocumentation)
            ]
        ),
        
        SidebarNode(
            title: "Personal",
            systemImage: "checklist",
            destination: .personalHome,
            children: [
                SidebarNode(title: "Events & Reminders", systemImage: "sun.max", destination: .personalEventsReminder),
                SidebarNode(title: "Buying List", systemImage: "calendar", destination: .personalBuyingList),
                SidebarNode(title: "Trip Planning", systemImage: "checkmark", destination: .personalTripPlanning),
                
                SidebarNode(
                    title: "Cheryl Outfit Management",
                    systemImage: "chart.line.uptrend.xyaxis",
                    destination: .cherylOutfitHome,
                    children: [
                        SidebarNode(title: "Inspirations", systemImage: "lightbulb", destination: .outfitInspirations),
                        SidebarNode(title: "Wardobe", systemImage: "tshirt", destination: .outfitWardrobe),
                        SidebarNode(title: "Wishlist", systemImage: "star", destination: .outfitWishList)
                    ]
                ),
                
                SidebarNode(title: "Outfit & Photogrphy", systemImage: "checkmark", destination: .personalOutfitPhotogrphy),
                
                //
                SidebarNode(
                    title: "Personal Finance",
                    systemImage: "chart.line.uptrend.xyaxis",
                    destination: .personalFinanceHome,
                    children: [
                        SidebarNode(title: "Investing", systemImage: "chart.line.uptrend.xyaxis", destination: .personalFinanceInvesting),
                        SidebarNode(title: "Tax", systemImage: "percent", destination: .personalFinanceTax),
                        SidebarNode(title: "Housing", systemImage: "house", destination: .personalFinanceHousing)
                    ]
                )
            ]
        ),
        SidebarNode(
            title: "Music",
            systemImage: "music.note.list",
            destination: .musicHome,
            children: [
                SidebarNode(title: "Practice Log", systemImage: "pencil.and.list.clipboard", destination: .musicPracticeLog),
                SidebarNode(title: "Counterpoint Study", systemImage: "music.quarternote.3", destination: .musicCounterpointStudy),
                SidebarNode(title: "Music Forms", systemImage: "music.quarternote.3", destination: .musicMusicForms),
                SidebarNode(title: "Harmony Study", systemImage: "music.quarternote.3", destination: .musicHarmonyStudy),
                SidebarNode(title: "Compositional Analysis", systemImage: "waveform", destination: .musicCompositionalAnalysis)
            ]
        ),
        SidebarNode(
            title: "Settings",
            systemImage: "gear",
            destination: .settingsHome,
            children: [
                SidebarNode(title: "General", systemImage: "slider.horizontal.3", destination: .settingsGeneral),
                SidebarNode(title: "Integrations", systemImage: "link", destination: .settingsIntegrations),
                SidebarNode(title: "Advanced", systemImage: "wrench.and.screwdriver", destination: .settingsAdvanced)
            ]
        )
    ]
}
