import SwiftUI

struct SettingsSheet: View {
    @Environment(ReadingSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings

        NavigationStack {
            ZStack {
                settings.theme.backgroundColor
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 32) {
                        // Font Size
                        settingsSection("Text Size") {
                            HStack(spacing: 20) {
                                Text("A")
                                    .font(.system(size: 14, design: .serif))
                                    .foregroundStyle(settings.theme.secondaryTextColor)

                                Slider(value: $settings.fontSize, in: 14...28, step: 1)
                                    .tint(Color(red: 0.55, green: 0.36, blue: 0.22))

                                Text("A")
                                    .font(.system(size: 24, design: .serif))
                                    .foregroundStyle(settings.theme.textColor)
                            }
                        }

                        // Font Family
                        settingsSection("Typeface") {
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                                GridItem(.flexible()),
                            ], spacing: 12) {
                                ForEach(SerifFont.allCases, id: \.self) { font in
                                    Button {
                                        withAnimation(.spring(response: 0.3)) {
                                            settings.serifFont = font
                                        }
                                    } label: {
                                        VStack(spacing: 6) {
                                            Text("Aa")
                                                .font(.custom(font.rawValue, size: 24))
                                                .foregroundStyle(
                                                    settings.serifFont == font
                                                        ? settings.theme.textColor
                                                        : settings.theme.secondaryTextColor
                                                )

                                            Text(font.displayName)
                                                .font(.system(size: 11))
                                                .foregroundStyle(settings.theme.secondaryTextColor)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(settings.serifFont == font
                                                    ? Color.white.opacity(0.08)
                                                    : .clear)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .strokeBorder(
                                                            settings.serifFont == font
                                                                ? Color.white.opacity(0.15)
                                                                : Color.white.opacity(0.05),
                                                            lineWidth: 1
                                                        )
                                                )
                                        )
                                    }
                                }
                            }
                        }

                        // Page Theme
                        settingsSection("Page Color") {
                            HStack(spacing: 16) {
                                ForEach(PageTheme.allCases, id: \.self) { theme in
                                    Button {
                                        withAnimation(.spring(response: 0.3)) {
                                            settings.theme = theme
                                        }
                                    } label: {
                                        VStack(spacing: 8) {
                                            Circle()
                                                .fill(theme.previewColor)
                                                .frame(width: 44, height: 44)
                                                .overlay(
                                                    Circle()
                                                        .strokeBorder(
                                                            settings.theme == theme
                                                                ? Color(red: 0.55, green: 0.36, blue: 0.22)
                                                                : Color.gray.opacity(0.3),
                                                            lineWidth: settings.theme == theme ? 3 : 1
                                                        )
                                                )
                                                .scaleEffect(settings.theme == theme ? 1.1 : 1.0)

                                            Text(theme.displayName)
                                                .font(.system(size: 12))
                                                .foregroundStyle(settings.theme.secondaryTextColor)
                                        }
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }

                        // Line Spacing
                        settingsSection("Line Spacing") {
                            HStack(spacing: 20) {
                                Image(systemName: "text.line.first.and.arrowtriangle.forward")
                                    .font(.system(size: 14))
                                    .foregroundStyle(settings.theme.secondaryTextColor)

                                Slider(value: $settings.lineSpacing, in: 2...14, step: 1)
                                    .tint(Color(red: 0.55, green: 0.36, blue: 0.22))

                                Image(systemName: "text.line.last.and.arrowtriangle.forward")
                                    .font(.system(size: 14))
                                    .foregroundStyle(settings.theme.textColor)
                            }
                        }

                        // Preview
                        settingsSection("Preview") {
                            Text("In the beginning was the Word, and the Word was with God, and the Word was God. The same was in the beginning with God. All things were made by him; and without him was not any thing made that was made.")
                                .font(settings.font)
                                .foregroundStyle(settings.theme.textColor)
                                .lineSpacing(settings.lineSpacing)
                                .kerning(0.3)
                                .padding(20)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(settings.theme.backgroundColor)
                                        .shadow(color: .black.opacity(0.2), radius: 4)
                                )
                        }
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Reading Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(Color(red: 0.55, green: 0.36, blue: 0.22))
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private func settingsSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .serif))
                .foregroundStyle(settings.theme.secondaryTextColor)
                .textCase(.uppercase)
                .tracking(1.5)

            content()
        }
    }
}
