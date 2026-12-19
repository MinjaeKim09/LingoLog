import CoreData
import Foundation

@MainActor
final class DataManager: ObservableObject {
    static let shared = DataManager()
    
    @Published var notificationHour: Int = 9 {
        didSet { saveNotificationTime() }
    }
    @Published var notificationMinute: Int = 0 {
        didSet { saveNotificationTime() }
    }
    @Published private(set) var storeError: String?
    @Published private(set) var isStoreReady = false
    /// Invalidates asynchronous work that was started against older learning data.
    @Published private(set) var learningDataGeneration = UUID()
    
    private let notificationHourKey = "notificationHour"
    private let notificationMinuteKey = "notificationMinute"
    
    private let container: NSPersistentContainer
    
    var viewContext: NSManagedObjectContext {
        container.viewContext
    }
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "LingoLog")
        let description = container.persistentStoreDescriptions.first
        if inMemory {
            description?.type = NSInMemoryStoreType
        }
        description?.shouldMigrateStoreAutomatically = true
        description?.shouldInferMappingModelAutomatically = true
        
        container.loadPersistentStores { description, error in
            if let error = error {
                AppLogger.data.error("Core Data failed to load: \(error.localizedDescription, privacy: .public)")
                self.storeError = error.localizedDescription
            } else {
                self.isStoreReady = true
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
        // Load notification time from UserDefaults or default to 9:00
        if UserDefaults.standard.object(forKey: notificationHourKey) != nil {
            self.notificationHour = UserDefaults.standard.integer(forKey: notificationHourKey)
        } else {
            self.notificationHour = 9 // Default to 9 AM
        }
        
        if UserDefaults.standard.object(forKey: notificationMinuteKey) != nil {
            self.notificationMinute = UserDefaults.standard.integer(forKey: notificationMinuteKey)
        } else {
            self.notificationMinute = 0 // Default to 0 minutes
        }
    }
    
    private func saveNotificationTime() {
        UserDefaults.standard.set(notificationHour, forKey: notificationHourKey)
        UserDefaults.standard.set(notificationMinute, forKey: notificationMinuteKey)
    }
    
    @discardableResult
    func save() -> Bool {
        guard isStoreReady else {
            storeError = "Your learning data is unavailable. Please restart the app and try again."
            return false
        }
        if viewContext.hasChanges {
            do {
                try viewContext.save()
                self.objectWillChange.send()
                return true
            } catch {
                AppLogger.data.error("Error saving context: \(error.localizedDescription, privacy: .public)")
                viewContext.rollback()
                storeError = "Could not save your changes. Please try again."
                return false
            }
        }
        return true
    }
    
    @discardableResult
    func addWord(word: String, translation: String, language: String, context: String? = nil) -> Bool {
        _ = WordEntry.create(in: viewContext, 
                                      word: word, 
                                      translation: translation, 
                                      language: language, 
                                      contextString: context)
        return save()
    }
    
    @discardableResult
    func deleteWord(_ word: WordEntry) -> Bool {
        viewContext.delete(word)
        return save()
    }

    @discardableResult
    func deleteWords(_ words: [WordEntry]) -> Bool {
        words.forEach(viewContext.delete)
        return save()
    }

    /// Relabels a user-selected vocabulary bucket. This is intentionally explicit because
    /// records created by older app versions stored the translation destination in `language`,
    /// and the correct learning language cannot be inferred reliably from short terms.
    @discardableResult
    func relabelWords(from currentLanguage: String, to learningLanguage: String) -> Int {
        guard !currentLanguage.isEmpty,
              !learningLanguage.isEmpty,
              currentLanguage != learningLanguage else { return 0 }

        let request: NSFetchRequest<WordEntry> = WordEntry.fetchRequest()
        request.predicate = NSPredicate(format: "language == %@", currentLanguage)

        do {
            let words = try viewContext.fetch(request)
            words.forEach { $0.language = learningLanguage }
            return save() ? words.count : 0
        } catch {
            AppLogger.data.error("Unable to relabel vocabulary: \(error.localizedDescription, privacy: .public)")
            return 0
        }
    }

    /// Deletes every locally stored word and generated story. This is intentionally explicit so
    /// the Settings action can truthfully promise to reset all learning data.
    @discardableResult
    func deleteAllLearningData() -> Bool {
        for entityName in ["WordEntry", "DailyStory"] {
            let request = NSFetchRequest<NSManagedObject>(entityName: entityName)
            do {
                try viewContext.fetch(request).forEach(viewContext.delete)
            } catch {
                AppLogger.data.error("Unable to reset \(entityName, privacy: .public): \(error.localizedDescription, privacy: .public)")
                viewContext.rollback()
                storeError = "Could not reset your learning data. Please try again."
                return false
            }
        }
        guard save() else { return false }
        learningDataGeneration = UUID()
        return true
    }
    
    func fetchWords(for language: String? = nil) -> [WordEntry] {
        let request: NSFetchRequest<WordEntry> = WordEntry.fetchRequest()
        
        if let language = language {
            request.predicate = NSPredicate(format: "language == %@", language)
        }
        
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \WordEntry.dateAdded, ascending: false)
        ]
        
        do {
            return try viewContext.fetch(request)
        } catch {
            AppLogger.data.error("Error fetching words: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }
    
    func fetchWordsDueForReview() -> [WordEntry] {
        let request: NSFetchRequest<WordEntry> = WordEntry.fetchRequest()
        request.predicate = NSPredicate(format: "isMastered == NO AND (nextReviewDate == nil OR nextReviewDate <= %@)", Date() as NSDate)
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \WordEntry.nextReviewDate, ascending: true)
        ]
        
        do {
            return try viewContext.fetch(request)
        } catch {
            AppLogger.data.error("Error fetching words due for review: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }
    
    func getAvailableLanguages() -> [String] {
        let request = NSFetchRequest<NSDictionary>(entityName: "WordEntry")
        request.propertiesToFetch = ["language"]
        request.returnsDistinctResults = true
        request.resultType = .dictionaryResultType

        do {
            let results = try viewContext.fetch(request)
            return results.compactMap { $0["language"] as? String }.sorted()
        } catch {
            AppLogger.data.error("Error fetching languages: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }
}
