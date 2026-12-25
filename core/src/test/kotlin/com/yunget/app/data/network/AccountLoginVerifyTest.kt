package com.yunget.app.data.network

import kotlinx.coroutines.runBlocking
import okhttp3.Interceptor
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Protocol
import okhttp3.Response
import okhttp3.ResponseBody.Companion.toResponseBody
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AccountLoginVerifyTest {
    private fun fakeClient(
        code: Int = 200,
        body: String = "{}",
        headers: Map<String, String> = emptyMap(),
        onRequest: (okhttp3.Request) -> Unit = {},
    ): OkHttpClient = OkHttpClient.Builder()
        .addInterceptor(Interceptor { chain ->
            val request = chain.request()
            onRequest(request)
            Response.Builder()
                .request(request)
                .protocol(Protocol.HTTP_1_1)
                .code(code)
                .message(if (code == 200) "OK" else "ERR")
                .apply { headers.forEach { (k, v) -> addHeader(k, v) } }
                .body(body.toResponseBody("application/json".toMediaType()))
                .build()
        })
        .build()

    @Test
    fun `guest account info is not a login state`() {
        assertNull(parseQuarkUcAccountInfo("""{"success":false,"data":{"nickname":"游客"}}""", "夸克用户"))
        assertNull(parseQuarkUcAccountInfo("""{"success":true,"data":{}}""", "夸克用户"))
        assertNull(parseQuarkUcAccountInfo("""{"status":401,"message":"require login [guest]"}""", "UC用户"))
    }

    @Test
    fun `valid account info returns nickname or fallback when identity exists`() {
        assertEquals(
            "KissMe",
            parseQuarkUcAccountInfo("""{"success":true,"data":{"nickname":"KissMe"}}""", "夸克用户"),
        )
        assertEquals(
            "UC用户",
            parseQuarkUcAccountInfo("""{"success":true,"data":{"uid":12345}}""", "UC用户"),
        )
        assertEquals(
            "夸克用户",
            parseQuarkUcAccountInfo("""{"code":"OK","data":{"total_capacity":1024}}""", "夸克用户"),
        )
        assertNull(parseQuarkUcAccountInfo("""{"success":true,"data":{"uid":0}}""", "夸克用户"))
    }

    @Test
    fun `uc guest cookie is rejected by fetchNickname`() = runBlocking {
        var requestedUrl = ""
        val api = UCApi {
            fakeClient(body = """{"success":false,"data":{}}""", onRequest = { requestedUrl = it.url.toString() })
        }
        assertNull(api.fetchNickname("__pus=guest; __puus=guest"))
        assertTrue(requestedUrl.startsWith("https://drive.uc.cn/account/info"))
        assertTrue(requestedUrl.contains("platform=pc"))
    }

    @Test
    fun `quark guest cookie is rejected by fetchNickname`() = runBlocking {
        val api = QuarkApi { fakeClient(body = """{"success":false,"data":{}}""") }
        assertNull(api.fetchNickname("__pus=guest; __puus=guest"))
    }

    @Test
    fun `fetchNickname returns real nickname for logged in account`() = runBlocking {
        val uc = UCApi { fakeClient(body = """{"success":true,"data":{"nickname":"UC 测试号"}}""") }
        val quark = QuarkApi { fakeClient(body = """{"success":true,"data":{"nickname":"夸克测试号"}}""") }
        assertEquals("UC 测试号", uc.fetchNickname("__pus=a; __puus=b"))
        assertEquals("夸克测试号", quark.fetchNickname("__pus=a; __puus=b"))
    }

    @Test
    fun `refreshSession rejects 401 instead of treating it as success`() = runBlocking {
        var sinkCalls = 0
        val uc = UCApi { fakeClient(code = 401, body = """{"status":401,"message":"require login [guest]"}""") }
        uc.cookieSink = { _, _ -> sinkCalls++ }
        assertNull(uc.refreshSession("__pus=a; __puus=old"))

        val quark = QuarkApi { fakeClient(code = 401, body = """{"status":401,"message":"require login [guest]"}""") }
        quark.cookieSink = { _, _ -> sinkCalls++ }
        assertNull(quark.refreshSession("__pus=a; __puus=old"))
        assertEquals(0, sinkCalls)
    }

    @Test
    fun `refreshSession merges new puus on success`() = runBlocking {
        val cookie = "__pus=a; __puus=old"
        val fresh = "__pus=a; __puus=new"
        val client = fakeClient(
            body = """{"status":200,"code":0,"data":{}}""",
            headers = mapOf("Set-Cookie" to "__puus=new; Path=/; Max-Age=10800"),
        )
        val uc = UCApi { client }
        var ucMerged: String? = null
        uc.cookieSink = { merged, _ -> ucMerged = merged }
        assertEquals(fresh, uc.refreshSession(cookie))
        assertEquals(fresh, ucMerged)

        val quark = QuarkApi { client }
        var quarkMerged: String? = null
        quark.cookieSink = { merged, _ -> quarkMerged = merged }
        assertEquals(fresh, quark.refreshSession(cookie))
        assertEquals(fresh, quarkMerged)
    }

    @Test
    fun `cloud list 401 surfaces relogin guidance rather than raw guest message`() = runBlocking {
        val api = QuarkApi { fakeClient(code = 401, body = """{"status":401,"message":"require login [guest]"}""") }
        val error = runCatching { api.listCloudFiles("0", "__pus=a; __puus=b") }.exceptionOrNull()
        assertTrue(error?.message.orEmpty().contains("登录已过期"))
        assertFalse(error?.message.orEmpty().contains("require login"))
    }
}
