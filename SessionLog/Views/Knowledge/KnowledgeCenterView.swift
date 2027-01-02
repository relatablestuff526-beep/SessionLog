import SwiftUI

struct KnowledgeCenterView: View {
    @State private var searchText = ""
    @State private var selectedCategory = "All"

    private var filteredArticles: [KnowledgeArticle] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return KnowledgeRepository.articles.filter { article in
            let matchesCat = selectedCategory == "All" || article.category == selectedCategory
            let matchesSearch = q.isEmpty ||
                article.title.lowercased().contains(q) ||
                article.summary.lowercased().contains(q) ||
                article.body.lowercased().contains(q)
            return matchesCat && matchesSearch
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(KnowledgeRepository.categories, id: \.self) { category in
                            Button {
                                selectedCategory = category
                            } label: {
                                Text(category)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(selectedCategory == category ? AppTheme.accentMuted : AppTheme.surface)
                                    )
                                    .foregroundStyle(selectedCategory == category ? AppTheme.accent : AppTheme.textSecondary)
                            }
                        }
                    }
                }

                CardView {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(AppTheme.secondaryAccent)
                        Text("Neutral educational summaries for general awareness. Not medical or legal advice.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                ForEach(filteredArticles) { article in
                    NavigationLink {
                        KnowledgeArticleDetailView(article: article)
                    } label: {
                        CardView {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(article.category.uppercased())
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(AppTheme.secondaryAccent)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textTertiary)
                                }
                                Text(article.title)
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text(article.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Knowledge Center")
        .searchable(text: $searchText, prompt: "Search topics")
    }
}

struct KnowledgeArticleDetailView: View {
    let article: KnowledgeArticle

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(article.category.uppercased())
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.secondaryAccent)
                        Text(article.title)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(article.body)
                            .font(.body)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Key Points")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        ForEach(article.keyPoints, id: \.self) { point in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "circle.fill")
                                    .font(.system(size: 5))
                                    .padding(.top, 6)
                                    .foregroundStyle(AppTheme.accent)
                                Text(point)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                        }
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("What Remains Uncertain", systemImage: "questionmark.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.caution)
                        Text(article.uncertaintyNote)
                            .font(.footnote)
                            .foregroundStyle(AppTheme.textSecondary)
                        Divider().overlay(AppTheme.separator)
                        Text(article.jurisdictionAndDate)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(article.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
