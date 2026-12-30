package com.sanad.study.data.model

data class FeatureFlags(
    val enableQuizzes: Boolean = true,
    val enableLeaderboard: Boolean = true,
    val enableStudyRooms: Boolean = false,
    val enableAiQuiz: Boolean = false,
    val enableComments: Boolean = true
)

data class XpRules(
    val publishNote: Int = 20,
    val receiveLike: Int = 5,
    val passQuiz: Int = 15,
    val addQuizQuestion: Int = 10,
    val addComment: Int = 3
)

data class RemoteAppConfig(
    val minVersionCode: Int = 1,
    val latestVersionCode: Int = 1,
    val forceUpdate: Boolean = false,
    val updateUrl: String = "",
    val announcement: String = "أهلاً بك في سند! شارك ملخصاتك ونافس زمايلك في لوحة الشرف.",
    val showAnnouncement: Boolean = true,
    val subjects: List<String> = listOf(
        "رياضيات", "فيزياء", "كيمياء", "أحياء", "برمجة", "لغة عربية", "لغة إنجليزية", "تاريخ"
    ),
    val features: FeatureFlags = FeatureFlags(),
    val xpRules: XpRules = XpRules()
)

data class StudyNote(
    val id: String = "",
    val title: String = "",
    val subject: String = "",
    val lesson: String = "",
    val content: String = "",
    val imageUrl: String = "",
    val authorId: String = "",
    val authorName: String = "طالب في سند",
    val likesCount: Int = 0,
    val likedBy: List<String> = emptyList(),
    val commentsCount: Int = 0,
    val createdAt: Long = System.currentTimeMillis()
)

data class NoteComment(
    val id: String = "",
    val noteId: String = "",
    val authorId: String = "",
    val authorName: String = "",
    val text: String = "",
    val createdAt: Long = System.currentTimeMillis()
)

data class QuizQuestion(
    val id: String = "",
    val subject: String = "",
    val lesson: String = "",
    val question: String = "",
    val options: List<String> = emptyList(),
    val correctIndex: Int = 0,
    val explanation: String = "",
    val authorName: String = "سند"
)

data class UserProfile(
    val uid: String = "",
    val name: String = "طالب جديد",
    val gradeOrMajor: String = "",
    val xp: Int = 0,
    val notesCount: Int = 0,
    val quizzesSolved: Int = 0,
    val streakDays: Int = 1,
    val badges: List<String> = emptyList()
)
