import SwiftUI

struct StoryView: View {
    let wordRepository: WordRepository
    let storyRepository: StoryRepository
    let storyService: StoryGenerationService
    let storeManager: StoreManager
    @ObservedObject var languageSpaceManager: LanguageSpaceManager
    
    @StateObject private var viewModel: StoryViewModel
    
    init(
        wordRepository: WordRepository,
        storyRepository: StoryRepository,
        storyService: StoryGenerationService? = nil,
        storeManager: StoreManager? = nil,
        languageSpaceManager: LanguageSpaceManager
    ) {
        let resolvedStoryService = storyService ?? .shared
        let resolvedStoreManager = storeManager ?? .shared
        self.wordRepository = wordRepository
        self.storyRepository = storyRepository
        self.storyService = resolvedStoryService
        self.storeManager = resolvedStoreManager
        self.languageSpaceManager = languageSpaceManager
        _viewModel = StateObject(wrappedValue: StoryViewModel(
            wordRepository: wordRepository,
            storyRepository: storyRepository,
            storyGenerationService: resolvedStoryService,
            storeManager: resolvedStoreManager,
            languageSpaceManager: languageSpaceManager
        ))
    }
    
    var body: some View {
        ZStack {
            AmbientBackground()
            
            switch viewModel.viewState {
            case .home:
                StoryHomeView(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .leading),
                        removal: .move(edge: .leading)
                    ))
            case .reading:
                StoryReadingView(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing),
                        removal: .move(edge: .trailing)
                    ))
            case .quiz:
                StoryQuizView(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing),
                        removal: .move(edge: .trailing)
                    ))
            case .history:
                StoryHistoryView(viewModel: viewModel)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing),
                        removal: .move(edge: .trailing)
                    ))
            }
        }
        .animation(Theme.Motion.standard, value: viewModel.viewState)
    }
}

#Preview {
    StoryView(
        wordRepository: WordRepository(dataManager: DataManager.shared),
        storyRepository: StoryRepository(dataManager: DataManager.shared),
        languageSpaceManager: LanguageSpaceManager.shared
    )
}
