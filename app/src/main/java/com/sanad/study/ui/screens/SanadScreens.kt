@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)

package com.sanad.study.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.sanad.study.BuildConfig
import com.sanad.study.data.model.*
import com.sanad.study.ui.theme.*

@Composable
fun FeedScreen(
    config: RemoteAppConfig,
    notes: List<StudyNote>,
    currentUser: UserProfile,
    onToggleLike: (StudyNote) -> Unit,
    onAddNote: (String, String, String, String) -> Unit,
    onLoadComments: (String, (List<NoteComment>) -> Unit) -> Unit,
    onAddComment: (String, String, (List<NoteComment>) -> Unit) -> Unit
) {
    var selectedSubject by remember { mutableStateOf("الكل") }
    var searchQuery by remember { mutableStateOf("") }
    var showAddDialog by remember { mutableStateOf(false) }
    var activeNoteForComments by remember { mutableStateOf<StudyNote?>(null) }
    val uriHandler = LocalUriHandler.current

    val filteredNotes = remember(notes, selectedSubject, searchQuery) {
        notes.filter { note ->
            val matchSub = selectedSubject == "الكل" || note.subject == selectedSubject
            val matchSearch = searchQuery.isBlank() ||
                note.title.contains(searchQuery, ignoreCase = true) ||
                note.lesson.contains(searchQuery, ignoreCase = true) ||
                note.content.contains(searchQuery, ignoreCase = true)
            matchSub && matchSearch
        }
    }

    Scaffold(
        floatingActionButton = {
            ExtendedFloatingActionButton(
                onClick = { showAddDialog = true },
                containerColor = SanadTeal,
                contentColor = Color.White,
                icon = { Icon(Icons.Default.Add, contentDescription = null) },
                text = { Text("شارك ملخص") }
            )
        }
    ) { padding ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            contentPadding = PaddingValues(top = 12.dp, bottom = 90.dp)
        ) {
            if (config.latestVersionCode > BuildConfig.VERSION_CODE && config.updateUrl.isNotBlank()) {
                item {
                    Card(
                        colors = CardDefaults.cardColors(containerColor = SanadAmber.copy(alpha = 0.2f)),
                        shape = RoundedCornerShape(14.dp)
                    ) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(Icons.Default.SystemUpdate, contentDescription = null, tint = SanadIndigo)
                            Spacer(Modifier.width(8.dp))
                            Text(
                                "يتوفر تحديث جديد لتطبيق سند!",
                                modifier = Modifier.weight(1f),
                                fontWeight = FontWeight.SemiBold
                            )
                            TextButton(onClick = { uriHandler.openUri(config.updateUrl) }) {
                                Text("تحديث")
                            }
                        }
                    }
                }
            }

            if (config.showAnnouncement && config.announcement.isNotBlank()) {
                item {
                    Card(
                        colors = CardDefaults.cardColors(containerColor = SanadIndigo),
                        shape = RoundedCornerShape(16.dp)
                    ) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(Icons.Default.Campaign, contentDescription = null, tint = SanadAmber)
                            Spacer(Modifier.width(10.dp))
                            Text(
                                config.announcement,
                                color = Color.White,
                                style = MaterialTheme.typography.bodyMedium
                            )
                        }
                    }
                }
            }

            item {
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = { searchQuery = it },
                    modifier = Modifier.fillMaxWidth(),
                    placeholder = { Text("ابحث عن درس أو مادة أو شرح...") },
                    leadingIcon = { Icon(Icons.Default.Search, contentDescription = null) },
                    singleLine = true,
                    shape = RoundedCornerShape(14.dp)
                )
            }

            item {
                val subjects = listOf("الكل") + config.subjects
                LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    items(subjects) { subject ->
                        FilterChip(
                            selected = selectedSubject == subject,
                            onClick = { selectedSubject = subject },
                            label = { Text(subject) }
                        )
                    }
                }
            }

            items(filteredNotes, key = { it.id }) { note ->
                val isLiked = note.likedBy.contains(currentUser.uid)
                NoteCard(
                    note = note,
                    isLiked = isLiked,
                    commentsEnabled = config.features.enableComments,
                    onLike = { onToggleLike(note) },
                    onOpenComments = { activeNoteForComments = note }
                )
            }

            if (filteredNotes.isEmpty()) {
                item {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 48.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text("لا توجد ملخصات مطابقة حالياً. كن أول من يشارك!", color = SanadTextMuted)
                    }
                }
            }
        }
    }

    if (showAddDialog) {
        AddNoteDialog(
            subjects = config.subjects,
            xpReward = config.xpRules.publishNote,
            onDismiss = { showAddDialog = false },
            onSave = { title, subject, lesson, content ->
                onAddNote(title, subject, lesson, content)
                showAddDialog = false
            }
        )
    }

    activeNoteForComments?.let { note ->
        CommentsDialog(
            note = note,
            onDismiss = { activeNoteForComments = null },
            onLoadComments = onLoadComments,
            onAddComment = onAddComment
        )
    }
}

@Composable
private fun NoteCard(
    note: StudyNote,
    isLiked: Boolean,
    commentsEnabled: Boolean,
    onLike: () -> Unit,
    onOpenComments: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        colors = CardDefaults.cardColors(containerColor = SanadSurface),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp),
        shape = RoundedCornerShape(16.dp)
    ) {
        Column(modifier = Modifier.padding(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Surface(
                    color = SanadTeal.copy(alpha = 0.14f),
                    shape = RoundedCornerShape(8.dp)
                ) {
                    Text(
                        note.subject,
                        color = SanadTeal,
                        style = MaterialTheme.typography.labelMedium,
                        fontWeight = FontWeight.Bold,
                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                    )
                }
                Spacer(Modifier.width(8.dp))
                if (note.lesson.isNotBlank()) {
                    Text(
                        note.lesson,
                        color = SanadTextMuted,
                        style = MaterialTheme.typography.labelMedium
                    )
                }
            }
            Spacer(Modifier.height(8.dp))
            Text(
                note.title,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold
            )
            Spacer(Modifier.height(6.dp))
            Text(
                note.content,
                style = MaterialTheme.typography.bodyMedium,
                color = Color(0xFF334155)
            )
            Spacer(Modifier.height(12.dp))
            Divider(color = Color(0xFFE2E8F0))
            Spacer(Modifier.height(6.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "بواسطة ${note.authorName}",
                    style = MaterialTheme.typography.labelSmall,
                    color = SanadTextMuted,
                    modifier = Modifier.weight(1f)
                )
                IconButton(onClick = onLike) {
                    Icon(
                        if (isLiked) Icons.Default.Favorite else Icons.Default.FavoriteBorder,
                        contentDescription = null,
                        tint = if (isLiked) Color(0xFFE11D48) else SanadTextMuted
                    )
                }
                Text("${note.likesCount}", style = MaterialTheme.typography.labelMedium)
                if (commentsEnabled) {
                    Spacer(Modifier.width(8.dp))
                    IconButton(onClick = onOpenComments) {
                        Icon(
                            Icons.Default.ChatBubbleOutline,
                            contentDescription = null,
                            tint = SanadTextMuted
                        )
                    }
                    Text("${note.commentsCount}", style = MaterialTheme.typography.labelMedium)
                }
            }
        }
    }
}

@Composable
private fun AddNoteDialog(
    subjects: List<String>,
    xpReward: Int,
    onDismiss: () -> Unit,
    onSave: (String, String, String, String) -> Unit
) {
    var title by remember { mutableStateOf("") }
    var subject by remember { mutableStateOf(subjects.firstOrNull() ?: "عام") }
    var lesson by remember { mutableStateOf("") }
    var content by remember { mutableStateOf("") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("مشاركة ملخص جديد (+$xpReward XP)") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    items(subjects) { s ->
                        FilterChip(
                            selected = subject == s,
                            onClick = { subject = s },
                            label = { Text(s) }
                        )
                    }
                }
                OutlinedTextField(
                    value = title,
                    onValueChange = { title = it },
                    label = { Text("عنوان الملخص") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                OutlinedTextField(
                    value = lesson,
                    onValueChange = { lesson = it },
                    label = { Text("اسم أو رقم الدرس") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                OutlinedTextField(
                    value = content,
                    onValueChange = { content = it },
                    label = { Text("اكتب الشرح أو الملاحظات") },
                    minLines = 3,
                    maxLines = 6,
                    modifier = Modifier.fillMaxWidth()
                )
            }
        },
        confirmButton = {
            Button(
                enabled = title.isNotBlank() && content.isNotBlank(),
                onClick = { onSave(title, subject, lesson, content) }
            ) {
                Text("نشر للجميع")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("إلغاء") }
        }
    )
}

@Composable
private fun CommentsDialog(
    note: StudyNote,
    onDismiss: () -> Unit,
    onLoadComments: (String, (List<NoteComment>) -> Unit) -> Unit,
    onAddComment: (String, String, (List<NoteComment>) -> Unit) -> Unit
) {
    var comments by remember { mutableStateOf<List<NoteComment>>(emptyList()) }
    var text by remember { mutableStateOf("") }

    LaunchedEffect(note.id) {
        onLoadComments(note.id) { comments = it }
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("نقاش: ${note.title}") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                if (comments.isEmpty()) {
                    Text("لا توجد تعليقات بعد. أضف أول سؤال أو إضافة!", color = SanadTextMuted)
                } else {
                    comments.takeLast(6).forEach { c ->
                        Column {
                            Text(c.authorName, fontWeight = FontWeight.Bold, style = MaterialTheme.typography.labelMedium)
                            Text(c.text, style = MaterialTheme.typography.bodySmall)
                        }
                    }
                }
                OutlinedTextField(
                    value = text,
                    onValueChange = { text = it },
                    placeholder = { Text("اكتب سؤالك أو تعليقك...") },
                    modifier = Modifier.fillMaxWidth()
                )
            }
        },
        confirmButton = {
            Button(
                enabled = text.isNotBlank(),
                onClick = {
                    val toSend = text
                    text = ""
                    onAddComment(note.id, toSend) { comments = it }
                }
            ) { Text("إرسال") }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("إغلاق") }
        }
    )
}

@Composable
fun QuizzesScreen(
    config: RemoteAppConfig,
    quizzes: List<QuizQuestion>,
    onQuizPassed: () -> Unit,
    onAddQuestion: (String, String, String, List<String>, Int, String) -> Unit
) {
    var showAddQuiz by remember { mutableStateOf(false) }

    Scaffold(
        floatingActionButton = {
            ExtendedFloatingActionButton(
                onClick = { showAddQuiz = true },
                containerColor = SanadIndigo,
                contentColor = Color.White,
                icon = { Icon(Icons.Default.Add, contentDescription = null) },
                text = { Text("أضف سؤالاً") }
            )
        }
    ) { padding ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            contentPadding = PaddingValues(top = 12.dp, bottom = 90.dp)
        ) {
            items(quizzes, key = { it.id }) { q ->
                QuizCard(question = q, onCorrect = onQuizPassed)
            }
        }
    }

    if (showAddQuiz) {
        AddQuizDialog(
            subjects = config.subjects,
            onDismiss = { showAddQuiz = false },
            onSave = { subject, lesson, qText, opts, correctIdx, exp ->
                onAddQuestion(subject, lesson, qText, opts, correctIdx, exp)
                showAddQuiz = false
            }
        )
    }
}

@Composable
private fun QuizCard(question: QuizQuestion, onCorrect: () -> Unit) {
    var picked by remember { mutableStateOf<Int?>(null) }

    Card(
        modifier = Modifier.fillMaxWidth(),
        colors = CardDefaults.cardColors(containerColor = SanadSurface),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp),
        shape = RoundedCornerShape(16.dp)
    ) {
        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    question.subject,
                    color = SanadTeal,
                    fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.labelMedium
                )
                Spacer(Modifier.width(8.dp))
                Text(
                    "بواسطة ${question.authorName}",
                    color = SanadTextMuted,
                    style = MaterialTheme.typography.labelSmall
                )
            }
            Text(
                question.question,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold
            )
            question.options.forEachIndexed { idx, opt ->
                val isSelected = picked == idx
                val isCorrectOption = idx == question.correctIndex
                val bg = when {
                    picked == null -> Color(0xFFF1F5F9)
                    isCorrectOption -> Color(0xFFDCFCE7)
                    isSelected -> Color(0xFFFEE2E2)
                    else -> Color(0xFFF1F5F9)
                }
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(bg)
                        .clickable(enabled = picked == null) {
                            picked = idx
                            if (idx == question.correctIndex) onCorrect()
                        }
                        .padding(12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(opt, modifier = Modifier.weight(1f))
                    if (picked != null && isCorrectOption) {
                        Icon(Icons.Default.CheckCircle, contentDescription = null, tint = Color(0xFF16A34A))
                    } else if (isSelected && !isCorrectOption) {
                        Icon(Icons.Default.Cancel, contentDescription = null, tint = Color(0xFFDC2626))
                    }
                }
            }
            if (picked != null && question.explanation.isNotBlank()) {
                Text(
                    "التفسير: ${question.explanation}",
                    style = MaterialTheme.typography.bodySmall,
                    color = SanadIndigo,
                    fontWeight = FontWeight.Medium
                )
            }
        }
    }
}

@Composable
private fun AddQuizDialog(
    subjects: List<String>,
    onDismiss: () -> Unit,
    onSave: (String, String, String, List<String>, Int, String) -> Unit
) {
    var subject by remember { mutableStateOf(subjects.firstOrNull() ?: "عام") }
    var lesson by remember { mutableStateOf("") }
    var qText by remember { mutableStateOf("") }
    var opt1 by remember { mutableStateOf("") }
    var opt2 by remember { mutableStateOf("") }
    var opt3 by remember { mutableStateOf("") }
    var opt4 by remember { mutableStateOf("") }
    var correctIdx by remember { mutableIntStateOf(0) }
    var explanation by remember { mutableStateOf("") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("إضافة سؤال امتحان للمجتمع") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    items(subjects) { s ->
                        FilterChip(selected = subject == s, onClick = { subject = s }, label = { Text(s) })
                    }
                }
                OutlinedTextField(value = qText, onValueChange = { qText = it }, label = { Text("نص السؤال") }, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = opt1, onValueChange = { opt1 = it }, label = { Text("اختيار 1") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = opt2, onValueChange = { opt2 = it }, label = { Text("اختيار 2") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = opt3, onValueChange = { opt3 = it }, label = { Text("اختيار 3") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = opt4, onValueChange = { opt4 = it }, label = { Text("اختيار 4") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Text("الإجابة الصحيحة:", style = MaterialTheme.typography.labelMedium)
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    listOf(0, 1, 2, 3).forEach { i ->
                        FilterChip(
                            selected = correctIdx == i,
                            onClick = { correctIdx = i },
                            label = { Text("${i + 1}") }
                        )
                    }
                }
                OutlinedTextField(value = explanation, onValueChange = { explanation = it }, label = { Text("تفسير الإجابة (اختياري)") }, modifier = Modifier.fillMaxWidth())
            }
        },
        confirmButton = {
            Button(
                enabled = qText.isNotBlank() && opt1.isNotBlank() && opt2.isNotBlank(),
                onClick = {
                    val opts = listOf(opt1, opt2, opt3, opt4).filter { it.isNotBlank() }
                    onSave(subject, lesson, qText, opts, correctIdx.coerceIn(0, opts.lastIndex), explanation)
                }
            ) { Text("نشر السؤال") }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("إلغاء") } }
    )
}

@Composable
fun LeaderboardScreen(users: List<UserProfile>) {
    LazyColumn(
        modifier = Modifier
            .fillMaxSize()
            .padding(horizontal = 16.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
        contentPadding = PaddingValues(vertical = 14.dp)
    ) {
        item {
            Card(
                colors = CardDefaults.cardColors(containerColor = SanadIndigo),
                shape = RoundedCornerShape(16.dp)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(16.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(Icons.Default.EmojiEvents, contentDescription = null, tint = SanadAmber, modifier = Modifier.size(36.dp))
                    Spacer(Modifier.width(12.dp))
                    Column {
                        Text("لوحة شرف سند", color = Color.White, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                        Text("الأكثر مساهمة ومذاكرة في المجتمع", color = Color.White.copy(alpha = 0.8f), style = MaterialTheme.typography.bodySmall)
                    }
                }
            }
        }

        itemsIndexed(users) { index, user ->
            val rankColor = when (index) {
                0 -> Color(0xFFF59E0B)
                1 -> Color(0xFF94A3B8)
                2 -> Color(0xFFB45309)
                else -> SanadTeal
            }
            Card(
                modifier = Modifier.fillMaxWidth(),
                colors = CardDefaults.cardColors(containerColor = SanadSurface),
                shape = RoundedCornerShape(14.dp)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(36.dp)
                            .clip(CircleShape)
                            .background(rankColor.copy(alpha = 0.18f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Text("${index + 1}", fontWeight = FontWeight.Bold, color = rankColor)
                    }
                    Spacer(Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(user.name, fontWeight = FontWeight.Bold)
                        Text(
                            "${user.notesCount} ملخص • ${user.streakDays} يوم متتالي",
                            style = MaterialTheme.typography.labelSmall,
                            color = SanadTextMuted
                        )
                    }
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.Star, contentDescription = null, tint = SanadAmber, modifier = Modifier.size(18.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("${user.xp} XP", fontWeight = FontWeight.Bold, color = SanadIndigo)
                    }
                }
            }
        }
    }
}

@Composable
fun ProfileScreen(
    user: UserProfile,
    isLiveConnected: Boolean,
    onUpdateProfile: (String, String) -> Unit
) {
    var name by remember(user.name) { mutableStateOf(user.name) }
    var grade by remember(user.gradeOrMajor) { mutableStateOf(user.gradeOrMajor) }
    var savedMsg by remember { mutableStateOf(false) }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        Card(
            colors = CardDefaults.cardColors(containerColor = SanadSurface),
            shape = RoundedCornerShape(16.dp),
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(user.name, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
                Text(
                    if (isLiveConnected) "متصل بـ Firebase • التحديثات عن بُعد فعّالة" else "وضع محلي مؤقت (اربط google-services.json للمزامنة الحية)",
                    style = MaterialTheme.typography.labelSmall,
                    color = if (isLiveConnected) SanadTeal else SanadAmber
                )
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    StatBadge("النقاط", "${user.xp} XP")
                    StatBadge("الملخصات", "${user.notesCount}")
                    StatBadge("الاختبارات", "${user.quizzesSolved}")
                    StatBadge("Streak", "${user.streakDays} يوم")
                }
            }
        }

        if (user.badges.isNotEmpty()) {
            Text("الأوسمة", fontWeight = FontWeight.Bold)
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                user.badges.forEach { badge ->
                    AssistChip(
                        onClick = {},
                        label = { Text(badge) },
                        leadingIcon = { Icon(Icons.Default.LocalFireDepartment, contentDescription = null, tint = SanadAmber) }
                    )
                }
            }
        }

        Text("تعديل بياناتك", fontWeight = FontWeight.Bold)
        OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("الاسم") }, modifier = Modifier.fillMaxWidth())
        OutlinedTextField(value = grade, onValueChange = { grade = it }, label = { Text("الصف / التخصص") }, modifier = Modifier.fillMaxWidth())
        Button(
            onClick = {
                onUpdateProfile(name, grade)
                savedMsg = true
            },
            modifier = Modifier.fillMaxWidth(),
            colors = ButtonDefaults.buttonColors(containerColor = SanadTeal)
        ) {
            Text("حفظ التعديلات")
        }
        if (savedMsg) {
            Text("تم حفظ بياناتك بنجاح!", color = SanadTeal, style = MaterialTheme.typography.labelMedium)
        }
    }
}

@Composable
private fun StatBadge(label: String, value: String) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, fontWeight = FontWeight.Bold, color = SanadIndigo)
        Text(label, style = MaterialTheme.typography.labelSmall, color = SanadTextMuted)
    }
}
