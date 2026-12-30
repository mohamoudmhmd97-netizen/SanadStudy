package com.sanad.study.data.repository

import android.content.Context
import com.google.firebase.FirebaseApp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.Query
import com.sanad.study.data.model.*
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

class SanadRepository(context: Context) {

    private val firebaseReady: Boolean = try {
        FirebaseApp.getApps(context).isNotEmpty()
    } catch (_: Exception) {
        false
    }

    private val auth: FirebaseAuth? = if (firebaseReady) FirebaseAuth.getInstance() else null
    private val db: FirebaseFirestore? = if (firebaseReady) FirebaseFirestore.getInstance() else null

    private val _config = MutableStateFlow(RemoteAppConfig())
    val config: StateFlow<RemoteAppConfig> = _config.asStateFlow()

    private val _notes = MutableStateFlow(sampleNotes())
    val notes: StateFlow<List<StudyNote>> = _notes.asStateFlow()

    private val _quizzes = MutableStateFlow(sampleQuizzes())
    val quizzes: StateFlow<List<QuizQuestion>> = _quizzes.asStateFlow()

    private val _leaderboard = MutableStateFlow(sampleUsers())
    val leaderboard: StateFlow<List<UserProfile>> = _leaderboard.asStateFlow()

    private val _currentUser = MutableStateFlow(
        UserProfile(
            uid = "local_user",
            name = "طالب سند",
            gradeOrMajor = "ثانوي / جامعة",
            xp = 45,
            notesCount = 1,
            streakDays = 2,
            badges = listOf("عضو مؤسس")
        )
    )
    val currentUser: StateFlow<UserProfile> = _currentUser.asStateFlow()

    private val _isLiveConnected = MutableStateFlow(false)
    val isLiveConnected: StateFlow<Boolean> = _isLiveConnected.asStateFlow()

    init {
        if (firebaseReady && auth != null && db != null) {
            signInIfNeeded()
            listenRemoteConfig()
            listenNotes()
            listenQuizzes()
            listenLeaderboard()
        }
    }

    private fun signInIfNeeded() {
        val a = auth ?: return
        val existing = a.currentUser
        if (existing != null) {
            loadOrCreateUser(existing.uid)
        } else {
            a.signInAnonymously().addOnSuccessListener { res ->
                res.user?.uid?.let { loadOrCreateUser(it) }
            }
        }
    }

    private fun loadOrCreateUser(uid: String) {
        val firestore = db ?: return
        val docRef = firestore.collection("study_users").document(uid)
        docRef.get().addOnSuccessListener { snap ->
            val user = snap.toObject(UserProfile::class.java)
            if (user != null) {
                _currentUser.value = user
            } else {
                val fresh = UserProfile(
                    uid = uid,
                    name = "طالب سند #${uid.take(4)}",
                    xp = 10,
                    streakDays = 1,
                    badges = listOf("بداية قوية")
                )
                _currentUser.value = fresh
                docRef.set(fresh)
            }
        }
    }

    private fun listenRemoteConfig() {
        db?.collection("study_config")?.document("app")
            ?.addSnapshotListener { snap, err ->
                if (err == null && snap != null && snap.exists()) {
                    snap.toObject(RemoteAppConfig::class.java)?.let {
                        _config.value = it
                        _isLiveConnected.value = true
                    }
                }
            }
    }

    private fun listenNotes() {
        db?.collection("study_notes")
            ?.orderBy("createdAt", Query.Direction.DESCENDING)
            ?.addSnapshotListener { snap, err ->
                if (err == null && snap != null) {
                    val remoteList = snap.documents.mapNotNull { doc ->
                        doc.toObject(StudyNote::class.java)?.copy(id = doc.id)
                    }
                    if (remoteList.isNotEmpty()) {
                        _notes.value = remoteList
                        _isLiveConnected.value = true
                    }
                }
            }
    }

    private fun listenQuizzes() {
        db?.collection("study_quizzes")
            ?.addSnapshotListener { snap, err ->
                if (err == null && snap != null) {
                    val remoteList = snap.documents.mapNotNull { doc ->
                        doc.toObject(QuizQuestion::class.java)?.copy(id = doc.id)
                    }
                    if (remoteList.isNotEmpty()) {
                        _quizzes.value = remoteList
                    }
                }
            }
    }

    private fun listenLeaderboard() {
        db?.collection("study_users")
            ?.orderBy("xp", Query.Direction.DESCENDING)
            ?.limit(30)
            ?.addSnapshotListener { snap, err ->
                if (err == null && snap != null) {
                    val users = snap.documents.mapNotNull { it.toObject(UserProfile::class.java) }
                    if (users.isNotEmpty()) {
                        _leaderboard.value = users
                    }
                }
            }
    }

    fun addNote(title: String, subject: String, lesson: String, content: String) {
        val me = _currentUser.value
        val note = StudyNote(
            id = "local_${System.currentTimeMillis()}",
            title = title.trim(),
            subject = subject.trim(),
            lesson = lesson.trim(),
            content = content.trim(),
            authorId = me.uid,
            authorName = me.name,
            createdAt = System.currentTimeMillis()
        )
        _notes.value = listOf(note) + _notes.value
        awardXp(_config.value.xpRules.publishNote, incrementNotes = true)

        val firestore = db
        if (firestore != null && auth?.currentUser != null) {
            val docRef = firestore.collection("study_notes").document()
            docRef.set(note.copy(id = docRef.id))
        }
    }

    fun toggleLike(note: StudyNote) {
        val uid = _currentUser.value.uid
        val alreadyLiked = note.likedBy.contains(uid)
        _notes.value = _notes.value.map { item ->
            if (item.id == note.id) {
                val updatedLikedBy = if (alreadyLiked) item.likedBy - uid else item.likedBy + uid
                val delta = if (alreadyLiked) -1 else 1
                item.copy(
                    likedBy = updatedLikedBy,
                    likesCount = (item.likesCount + delta).coerceAtLeast(0)
                )
            } else item
        }

        val firestore = db
        if (firestore != null && !note.id.startsWith("local_") && !note.id.startsWith("sample_")) {
            val ref = firestore.collection("study_notes").document(note.id)
            if (alreadyLiked) {
                ref.update(
                    "likedBy", FieldValue.arrayRemove(uid),
                    "likesCount", FieldValue.increment(-1)
                )
            } else {
                ref.update(
                    "likedBy", FieldValue.arrayUnion(uid),
                    "likesCount", FieldValue.increment(1)
                )
                if (note.authorId != uid && note.authorId.isNotBlank()) {
                    firestore.collection("study_users").document(note.authorId)
                        .update("xp", FieldValue.increment(_config.value.xpRules.receiveLike.toLong()))
                }
            }
        }
    }

    fun addQuizQuestion(
        subject: String,
        lesson: String,
        question: String,
        options: List<String>,
        correctIndex: Int,
        explanation: String
    ) {
        val me = _currentUser.value
        val quiz = QuizQuestion(
            id = "local_q_${System.currentTimeMillis()}",
            subject = subject.trim(),
            lesson = lesson.trim(),
            question = question.trim(),
            options = options,
            correctIndex = correctIndex,
            explanation = explanation.trim(),
            authorName = me.name
        )
        _quizzes.value = listOf(quiz) + _quizzes.value
        awardXp(_config.value.xpRules.addQuizQuestion)

        val firestore = db
        if (firestore != null && auth?.currentUser != null) {
            val ref = firestore.collection("study_quizzes").document()
            ref.set(quiz.copy(id = ref.id))
        }
    }

    fun recordQuizPassed() {
        awardXp(_config.value.xpRules.passQuiz, incrementQuizzes = true)
    }

    fun updateProfile(name: String, gradeOrMajor: String) {
        val updated = _currentUser.value.copy(
            name = name.trim().ifBlank { "طالب سند" },
            gradeOrMajor = gradeOrMajor.trim()
        )
        _currentUser.value = updated
        val firestore = db
        if (firestore != null && auth?.currentUser != null) {
            firestore.collection("study_users").document(updated.uid).set(updated)
        }
    }

    fun addComment(noteId: String, text: String, onDone: (List<NoteComment>) -> Unit) {
        val me = _currentUser.value
        val comment = NoteComment(
            id = "c_${System.currentTimeMillis()}",
            noteId = noteId,
            authorId = me.uid,
            authorName = me.name,
            text = text.trim()
        )
        awardXp(_config.value.xpRules.addComment)

        val firestore = db
        if (firestore != null && !noteId.startsWith("local_") && !noteId.startsWith("sample_")) {
            val ref = firestore.collection("study_comments").document()
            ref.set(comment.copy(id = ref.id)).addOnSuccessListener {
                firestore.collection("study_notes").document(noteId)
                    .update("commentsCount", FieldValue.increment(1))
                loadComments(noteId, onDone)
            }
        } else {
            onDone(listOf(comment))
        }
    }

    fun loadComments(noteId: String, onDone: (List<NoteComment>) -> Unit) {
        val firestore = db
        if (firestore == null || noteId.startsWith("sample_") || noteId.startsWith("local_")) {
            onDone(emptyList())
            return
        }
        firestore.collection("study_comments")
            .whereEqualTo("noteId", noteId)
            .get()
            .addOnSuccessListener { snap ->
                val list = snap.documents.mapNotNull { it.toObject(NoteComment::class.java) }
                    .sortedBy { it.createdAt }
                onDone(list)
            }
            .addOnFailureListener { onDone(emptyList()) }
    }

    private fun awardXp(points: Int, incrementNotes: Boolean = false, incrementQuizzes: Boolean = false) {
        val me = _currentUser.value
        val newXp = me.xp + points
        val newBadges = me.badges.toMutableList()
        if (newXp >= 100 && !newBadges.contains("مجتهد سند")) newBadges.add("مجتهد سند")
        if (incrementNotes && me.notesCount + 1 >= 5 && !newBadges.contains("منقذ ليلة الامتحان")) {
            newBadges.add("منقذ ليلة الامتحان")
        }
        val updated = me.copy(
            xp = newXp,
            notesCount = if (incrementNotes) me.notesCount + 1 else me.notesCount,
            quizzesSolved = if (incrementQuizzes) me.quizzesSolved + 1 else me.quizzesSolved,
            badges = newBadges
        )
        _currentUser.value = updated

        val firestore = db
        if (firestore != null && auth?.currentUser != null) {
            firestore.collection("study_users").document(updated.uid).set(updated)
        }
    }

    companion object {
        private fun sampleNotes() = listOf(
            StudyNote(
                id = "sample_1",
                title = "ملخص قانون أوم وتوصيل المقاومات",
                subject = "فيزياء",
                lesson = "الفصل الأول - الدرس 2",
                content = "في التوصيل على التوالي: التيار ثابت والجهد يتجزأ والمقاومة المكافئة مجموع المقاومات.\nفي التوصيل على التوازي: الجهد ثابت والتيار يتجزأ.",
                authorName = "أحمد محمود",
                likesCount = 14,
                commentsCount = 3
            ),
            StudyNote(
                id = "sample_2",
                title = "أهم قواعد الاشتقاق في سطور",
                subject = "رياضيات",
                lesson = "التفاضل - الدرس 1",
                content = "مشتقة الثابت = صفر.\nمشتقة x^n = n * x^(n-1).\nقاعدة السلسلة: اشتق الخارج ثم اضرب في مشتقة الداخل.",
                authorName = "سارة علي",
                likesCount = 21,
                commentsCount = 5
            )
        )

        private fun sampleQuizzes() = listOf(
            QuizQuestion(
                id = "sample_q1",
                subject = "فيزياء",
                lesson = "التيار الكهربي",
                question = "عند توصيل ثلاث مقاومات متساوية قيمة كل منها 6 أوم على التوازي، فإن المقاومة المكافئة تساوي:",
                options = listOf("18 أوم", "2 أوم", "3 أوم", "6 أوم"),
                correctIndex = 1,
                explanation = "في التوازي عند تساوي المقاومات: R_total = R / N = 6 / 3 = 2 أوم.",
                authorName = "أحمد محمود"
            ),
            QuizQuestion(
                id = "sample_q2",
                subject = "رياضيات",
                lesson = "التفاضل",
                question = "ما مشتقة الدالة f(x) = 3x² + 5؟",
                options = listOf("3x", "6x", "6x + 5", "x²"),
                correctIndex = 1,
                explanation = "مشتقة 3x² هي 6x، ومشتقة الثابت 5 هي صفر.",
                authorName = "سارة علي"
            )
        )

        private fun sampleUsers() = listOf(
            UserProfile("u1", "سارة علي", "ثالثة ثانوي", xp = 420, notesCount = 12, quizzesSolved = 18, streakDays = 9, badges = listOf("منقذ ليلة الامتحان", "دؤوب")),
            UserProfile("u2", "أحمد محمود", "هندسة", xp = 350, notesCount = 9, quizzesSolved = 14, streakDays = 6, badges = listOf("شارح متميز")),
            UserProfile("u3", "مريم حسن", "ثانية ثانوي", xp = 210, notesCount = 6, quizzesSolved = 11, streakDays = 4, badges = listOf("قناص الاختبارات"))
        )
    }
}
