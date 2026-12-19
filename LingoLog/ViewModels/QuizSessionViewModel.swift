import Foundation
import SwiftUI

enum QuizMode { case requiredReview, masteredRefresh }

@MainActor
final class QuizSessionViewModel: ObservableObject {
    @Published private(set) var wordsDueForReview: [WordEntry] = []
    @Published private(set) var currentWordIndex = 0
    @Published var showingAnswer = false
    @Published var userAnswer = ""
    @Published var isCorrect = false
    @Published private(set) var quizCompleted = false
    @Published private(set) var correctAnswers = 0
    @Published private(set) var totalQuestions = 0
    @Published private(set) var noWordsToRetake = false
    @Published var showFeedbackOverlay = false
    @Published var feedbackColor: Color = .clear
    @Published var feedbackIcon = ""
    @Published var wordToEdit: WordEntry?
    @Published private(set) var mode: QuizMode = .requiredReview
    @Published var errorMessage: String?

    private let wordRepository: WordRepository
    private let languageSpaceManager: LanguageSpaceManager
    let dataManager: DataManager
    private let studyHistoryManager: StudyHistoryManager
    private var sessionID = UUID()
    private var answeredQuestionID: UUID?
    private var delayedTask: Task<Void, Never>?

    init(wordRepository: WordRepository, dataManager: DataManager, languageSpaceManager: LanguageSpaceManager, studyHistoryManager: StudyHistoryManager = .shared) {
        self.wordRepository = wordRepository
        self.dataManager = dataManager
        self.languageSpaceManager = languageSpaceManager
        self.studyHistoryManager = studyHistoryManager
    }

    var currentWord: WordEntry? {
        guard currentWordIndex < wordsDueForReview.count else { return nil }
        return wordsDueForReview[currentWordIndex]
    }

    func loadWordsForQuiz(mode: QuizMode = .requiredReview) {
        invalidateSession()
        self.mode = mode
        let language = languageSpaceManager.activeSpace?.learningLanguageCode
        wordsDueForReview = mode == .requiredReview ? wordRepository.dueWords(for: language) : wordRepository.refreshWords(for: language)
        totalQuestions = wordsDueForReview.count
        currentWordIndex = 0
        correctAnswers = 0
        noWordsToRetake = false
        quizCompleted = wordsDueForReview.isEmpty
        showingAnswer = false
        userAnswer = ""
        isCorrect = false
        errorMessage = nil
    }

    func endSession() { invalidateSession() }

    func handleAnswerWithFeedback() {
        guard let word = currentWord, !showingAnswer, answeredQuestionID != word.id else { return }
        answeredQuestionID = word.id
        let answer = userAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        let correct = answer.localizedCaseInsensitiveCompare(word.translation ?? "") == .orderedSame
        isCorrect = correct
        word.updateMasteryLevel(correct: correct)
        guard dataManager.save() else {
            answeredQuestionID = nil
            errorMessage = dataManager.storeError ?? "Could not save this answer. Please try again."
            return
        }
        if correct {
            correctAnswers += 1
            studyHistoryManager.recordStudySession()
        }
        feedbackColor = correct ? Theme.Colors.success : Theme.Colors.error
        feedbackIcon = correct ? "checkmark.circle.fill" : "xmark.circle.fill"
        showFeedbackOverlay = true
        showingAnswer = !correct
        let expectedSession = sessionID
        delayedTask?.cancel()
        delayedTask = Task { [weak self] in
            try? await Task.sleep(for: correct ? .milliseconds(700) : .seconds(1))
            guard !Task.isCancelled, let self, self.sessionID == expectedSession else { return }
            self.showFeedbackOverlay = false
            if correct { self.moveToNextWord() }
        }
    }

    func moveToNextWord() {
        guard answeredQuestionID != nil, !quizCompleted else { return }
        delayedTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            showingAnswer = false
            showFeedbackOverlay = false
            userAnswer = ""
            answeredQuestionID = nil
            currentWordIndex += 1
            quizCompleted = currentWordIndex >= wordsDueForReview.count
        }
    }

    func retakeQuiz() {
        loadWordsForQuiz(mode: mode)
        noWordsToRetake = wordsDueForReview.isEmpty
    }

    private func invalidateSession() {
        delayedTask?.cancel()
        delayedTask = nil
        sessionID = UUID()
        answeredQuestionID = nil
    }

    deinit { delayedTask?.cancel() }
}
