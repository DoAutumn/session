import SwiftUI

struct ConfigSkeletonView: View {
    let layout: ConfigLayout

    var body: some View {
        if layout == .grid {
            gridSkeleton
        } else {
            listSkeleton
        }
    }

    private var gridSkeleton: some View {
        ScrollView {
            HStack(
                alignment: .top,
                spacing: SessionTheme.Spacing.lg
            ) {
                ForEach(0 ..< 2, id: \.self) { column in
                    LazyVStack(spacing: SessionTheme.Spacing.lg) {
                        ForEach(0 ..< 3, id: \.self) { row in
                            skeletonCard(
                                delay: Double(column * 3 + row) * 0.06
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, SessionTheme.Spacing.xxxl)
            .padding(.top, SessionTheme.Spacing.lg)
            .padding(.bottom, SessionTheme.Spacing.xxl)
        }
        .scrollIndicators(.never)
    }

    private var listSkeleton: some View {
        ScrollView {
            LazyVStack(spacing: SessionTheme.Spacing.md) {
                ForEach(0 ..< 4, id: \.self) { index in
                    skeletonCard(delay: Double(index) * 0.05)
                }
            }
            .padding(.horizontal, SessionTheme.Spacing.xxxl)
            .padding(.top, SessionTheme.Spacing.lg)
            .padding(.bottom, SessionTheme.Spacing.xxl)
        }
        .scrollIndicators(.never)
    }

    private func skeletonCard(delay: Double) -> some View {
        VStack(alignment: .leading, spacing: SessionTheme.Spacing.sm) {
            // Title
            skeletonRect(width: 140, height: 14)

            // Description line 1
            skeletonRect(height: 10)

            // Description line 2
            skeletonRect(width: 200, height: 10)

            // Badges
            HStack(spacing: SessionTheme.Spacing.sm) {
                skeletonRect(width: 64, height: 20)
                skeletonRect(width: 48, height: 20)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SessionTheme.Spacing.lg)
        .background(
            RoundedRectangle(
                cornerRadius: SessionTheme.Radius.md
            )
            .fill(SessionTheme.Colors.bgCard)
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: SessionTheme.Radius.md
            )
            .strokeBorder(
                SessionTheme.Colors.border, lineWidth: 1
            )
        )
        .shimmer(cornerRadius: SessionTheme.Radius.md)
    }

    private func skeletonRect(
        width: CGFloat? = nil,
        height: CGFloat
    ) -> some View {
        RoundedRectangle(cornerRadius: SessionTheme.Radius.xs)
            .fill(SessionTheme.Colors.bgElevated)
            .frame(
                maxWidth: width ?? .infinity,
                minHeight: height,
                maxHeight: height,
                alignment: .leading
            )
    }
}
