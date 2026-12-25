package com.yunget.app.ui.screens

import com.yunget.app.data.db.DownloadTaskEntity
import com.yunget.app.ui.items.DownloadPrimaryActionKind
import com.yunget.app.ui.items.DownloadTaskListItem
import com.yunget.app.ui.items.downloadPrimaryActionKind
import com.yunget.app.ui.items.downloadSourceHost
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DownloadTwoPaneLogicTest {
    private val tasks = listOf(
        DownloadTaskListItem(1, "film.mp4", DownloadTaskEntity.STATUS_DOWNLOADING, false, "uc", "dl.example.com"),
        DownloadTaskListItem(2, "archive.zip", DownloadTaskEntity.STATUS_COMPLETED, true, "quark", "pan.quark.cn"),
        DownloadTaskListItem(3, "broken.iso", DownloadTaskEntity.STATUS_FAILED, false, "baidu", "d.pcs.baidu.com"),
    )

    @Test
    fun filterSplitsAllActiveAndCompleted() {
        assertEquals(listOf(1L, 2L, 3L), filterDownloadTasks(tasks, DownloadListFilter.All, "").map { it.id })
        assertEquals(listOf(1L, 3L), filterDownloadTasks(tasks, DownloadListFilter.Active, "").map { it.id })
        assertEquals(listOf(2L), filterDownloadTasks(tasks, DownloadListFilter.Completed, "").map { it.id })
    }

    @Test
    fun searchMatchesFileNamePlatformAndHost() {
        assertTrue(matchesDownloadSearch(tasks[0], "film"))
        assertTrue(matchesDownloadSearch(tasks[0], "uc"))
        assertTrue(matchesDownloadSearch(tasks[0], "dl.example.com"))
        assertEquals(listOf(2L), filterDownloadTasks(tasks, DownloadListFilter.All, "quark").map { it.id })
        assertEquals(emptyList<Long>(), filterDownloadTasks(tasks, DownloadListFilter.Completed, "uc").map { it.id })
    }

    @Test
    fun reconcileKeepsValidSelectionAndFallsBackToFirstVisible() {
        assertEquals(2L, reconcileSelectedDownloadTask(2L, listOf(1L, 2L, 3L)))
        assertEquals(1L, reconcileSelectedDownloadTask(9L, listOf(1L, 2L, 3L)))
        assertEquals(1L, reconcileSelectedDownloadTask(null, listOf(1L, 2L, 3L)))
        assertNull(reconcileSelectedDownloadTask(1L, emptyList()))
    }

    @Test
    fun sourceHostHandlesPortsQueriesAndNonHttpUrls() {
        assertEquals("dl.example.com", downloadSourceHost("https://dl.example.com:8443/file?token=1"))
        assertEquals("pan.quark.cn", downloadSourceHost("https://pan.quark.cn/s/abc#frag"))
        assertEquals("", downloadSourceHost("magnet:?xt=urn:btih:abc"))
        assertEquals("", downloadSourceHost(""))
    }

    @Test
    fun primaryActionMatchesTaskState() {
        assertEquals(DownloadPrimaryActionKind.Pause, downloadPrimaryActionKind(tasks[0]))
        assertEquals(DownloadPrimaryActionKind.Open, downloadPrimaryActionKind(tasks[1]))
        assertEquals(DownloadPrimaryActionKind.Retry, downloadPrimaryActionKind(tasks[2]))
        assertNull(
            downloadPrimaryActionKind(
                DownloadTaskListItem(4, "deleted.bin", DownloadTaskEntity.STATUS_COMPLETED, hasSavedFile = false)
            )
        )
    }
}
