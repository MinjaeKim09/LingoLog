import Foundation

/// The app's composition root. Production uses the default services while tests and previews
/// can provide isolated instances without changing global state.
@MainActor
final class AppEnvironment {
    let dataManager: DataManager
    let wordRepository: WordRepository
    let storyRepository: StoryRepository
    let userManager: UserManager
    let translationService: TranslationService
    let storyService: StoryGenerationService
    let storeManager: StoreManager
    let languageSpaceManager: LanguageSpaceManager

    init(
        dataManager: DataManager? = nil,
        userManager: UserManager? = nil,
        translationService: TranslationService? = nil,
        storyService: StoryGenerationService? = nil,
        storeManager: StoreManager? = nil
    ) {
        self.dataManager = dataManager ?? .shared
        self.userManager = userManager ?? .shared
        self.translationService = translationService ?? .shared
        self.storyService = storyService ?? .shared
        self.storeManager = storeManager ?? .shared
        self.languageSpaceManager = LanguageSpaceManager(dataManager: self.dataManager)
        self.wordRepository = WordRepository(dataManager: self.dataManager)
        self.storyRepository = StoryRepository(dataManager: self.dataManager)
    }
}
