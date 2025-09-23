//
//  ContentView.swift
//  Productivity App Demo
//
//  Created by Jiayou Tao on 9/23/25.

import SwiftUI

struct TestContentView: View {
    
    @State private var storedValue: String = ""
    @State private var fetchedValue: String = ""
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Hello, world!efwewf")
            Text("this is a test!!")
            Button("Saving") {
                saveToKeychain()
            }
            Button("Read") {
                readFromKeychain()
            }
            
            Text("Stored value: \(storedValue)")
            Text("Fetched value: \(fetchedValue)")
            
        }
        .padding(20)
    }
    
    private func saveToKeychain() {
        KeychainStore.set("abcdef", key: "demo_key")
        storedValue = "abcdef"
    }
    
    private func readFromKeychain() {
        do {
            let ret = try KeychainStore.get("demo_key")
            fetchedValue = ret
        }catch {
            fetchedValue = "Error when fetching keychain value"
        }
    }
    
}

#Preview {
    TestContentView()
}
