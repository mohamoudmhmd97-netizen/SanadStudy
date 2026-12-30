@file:OptIn(ExperimentalMaterial3Api::class)

package com.sanad.study

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.EmojiEvents
import androidx.compose.material.icons.filled.MenuBook
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Quiz
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import com.sanad.study.data.repository.SanadRepository
import com.sanad.study.ui.screens.*
import com.sanad.study.ui.theme.SanadIndigo
import com.sanad.study.ui.theme.SanadTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val repo = SanadRepository(applicationContext)

        setContent {
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                SanadTheme {
                    val config by repo.config.collectAsState()
                    val notes by repo.notes.collectAsState()
                    val quizzes by repo.quizzes.collectAsState()
                    val leaderboard by repo.leaderboard.collectAsState()
                    val user by repo.currentUser.collectAsState()
                    val isLive by repo.isLiveConnected.collectAsState()
                    val uriHandler = LocalUriHandler.current

                    var selectedTab by remember { mutableIntStateOf(0) }

                    // حماية التحديث الإجباري عن بُعد
                    if (config.forceUpdate && BuildConfig.VERSION_CODE < config.minVersionCode) {
                        AlertDialog(
                            onDismissRequest = {},
                            title = { Text("تحديث ضروري") },
                            text = { Text("يرجى تحديث تطبيق سند للاستمرار في استخدام الميزات الجديدة.") },
                            confirmButton = {
                                if (config.updateUrl.isNotBlank()) {
                                    Button(onClick = { uriHandler.openUri(config.updateUrl) }) {
                                        Text("تحديث الآن")
                                    }
                                }
                            }
                        )
                    }

                    Scaffold(
                        topBar = {
                            TopAppBar(
                                title = { Text("سَند • مجتمع المذاكرة", fontWeight = FontWeight.Bold) },
                                colors = TopAppBarDefaults.topAppBarColors(
                                    containerColor = SanadIndigo,
                                    titleContentColor = MaterialTheme.colorScheme.onPrimary
                                )
                            )
                        },
                        bottomBar = {
                            NavigationBar {
                                NavigationBarItem(
                                    selected = selectedTab == 0,
                                    onClick = { selectedTab = 0 },
                                    icon = { Icon(Icons.Default.MenuBook, contentDescription = null) },
                                    label = { Text("الملخصات") }
                                )
                                if (config.features.enableQuizzes) {
                                    NavigationBarItem(
                                        selected = selectedTab == 1,
                                        onClick = { selectedTab = 1 },
                                        icon = { Icon(Icons.Default.Quiz, contentDescription = null) },
                                        label = { Text("الامتحانات") }
                                    )
                                }
                                if (config.features.enableLeaderboard) {
                                    NavigationBarItem(
                                        selected = selectedTab == 2,
                                        onClick = { selectedTab = 2 },
                                        icon = { Icon(Icons.Default.EmojiEvents, contentDescription = null) },
                                        label = { Text("الشرف") }
                                    )
                                }
                                NavigationBarItem(
                                    selected = selectedTab == 3,
                                    onClick = { selectedTab = 3 },
                                    icon = { Icon(Icons.Default.Person, contentDescription = null) },
                                    label = { Text("حسابي") }
                                )
                            }
                        }
                    ) { innerPadding ->
                        Box(
                            modifier = Modifier
                                .fillMaxSize()
                                .padding(innerPadding)
                        ) {
                            when (selectedTab) {
                                0 -> FeedScreen(
                                    config = config,
                                    notes = notes,
                                    currentUser = user,
                                    onToggleLike = repo::toggleLike,
                                    onAddNote = repo::addNote,
                                    onLoadComments = repo::loadComments,
                                    onAddComment = repo::addComment
                                )
                                1 -> QuizzesScreen(
                                    config = config,
                                    quizzes = quizzes,
                                    onQuizPassed = repo::recordQuizPassed,
                                    onAddQuestion = repo::addQuizQuestion
                                )
                                2 -> LeaderboardScreen(users = leaderboard)
                                3 -> ProfileScreen(
                                    user = user,
                                    isLiveConnected = isLive,
                                    onUpdateProfile = repo::updateProfile
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
