(function () {
  const REPO = 'KissMeml/Shiyun';
  const API = `https://api.github.com/repos/${REPO}/releases/latest`;
  const releaseLine = document.getElementById('release-line');

  function setAsset(key, url, note) {
    document.querySelectorAll(`[data-asset="${key}"]`).forEach((a) => { a.href = url; });
    if (note) {
      document.querySelectorAll(`[data-asset-note="${key}"]`).forEach((el) => { el.textContent = note; });
    }
  }

  async function loadRelease() {
    try {
      const res = await fetch(API, { headers: { Accept: 'application/vnd.github+json' } });
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const rel = await res.json();
      const tag = rel.tag_name || 'latest';
      const assets = Array.isArray(rel.assets) ? rel.assets : [];
      const pick = (test) => assets.find((a) => test(a.name || ''));
      const apk = pick((n) => n.endsWith('.apk'));
      const setup = pick((n) => n.endsWith('Windows-x64-Setup.exe'));
      const portable = pick((n) => n.endsWith('Windows-x64-portable.zip'));
      const ipa = pick((n) => n.endsWith('-iOS-unsigned.ipa'));
      if (apk) { setAsset('apk', apk.browser_download_url, `${tag} · ${(apk.size / 1048576).toFixed(1)} MB`); }
      if (setup) { setAsset('setup', setup.browser_download_url, `${tag} · ${(setup.size / 1048576).toFixed(1)} MB`); }
      if (portable) { setAsset('portable', portable.browser_download_url, `${tag} · ${(portable.size / 1048576).toFixed(1)} MB`); }
      if (ipa) { setAsset('ipa', ipa.browser_download_url, `${tag} · 未签名 IPA · ${(ipa.size / 1048576).toFixed(1)} MB`); }
      if (releaseLine) releaseLine.textContent = `当前最新版本 ${tag}${apk ? ' · Android' : ''}${setup ? ' · Windows' : ''}${ipa ? ' · iOS' : ''}`;
    } catch (e) {
      if (releaseLine) releaseLine.textContent = '暂时无法读取最新版本，点击下方按钮会跳转到 GitHub Releases。';
    }
  }

  async function loadAnnouncements() {
    const box = document.getElementById('announcements-list');
    if (!box) return;
    try {
      const res = await fetch('announcements.json', { cache: 'no-store' });
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const data = await res.json();
      const items = Array.isArray(data) ? data : (Array.isArray(data.items) ? data.items : []);
      if (!items.length) { box.innerHTML = '<article class="card announcement"><p>暂无公告。</p></article>'; return; }
      items.sort((a, b) => Number(!!b.pinned) - Number(!!a.pinned));
      box.innerHTML = '';
      for (const item of items) {
        const art = document.createElement('article');
        art.className = 'card announcement';
        const meta = document.createElement('div');
        meta.className = 'meta';
        if (item.pinned) { const p = document.createElement('span'); p.className = 'pill blue'; p.textContent = '置顶'; meta.appendChild(p); }
        if (item.important) { const p = document.createElement('span'); p.className = 'pill red'; p.textContent = '重要'; meta.appendChild(p); }
        const title = document.createElement('span'); title.className = 'title'; title.textContent = item.title || ''; meta.appendChild(title);
        if (item.date) { const d = document.createElement('span'); d.className = 'date'; d.textContent = item.date; meta.appendChild(d); }
        const body = document.createElement('div'); body.className = 'body'; body.textContent = item.body || '';
        art.appendChild(meta); art.appendChild(body); box.appendChild(art);
      }
    } catch (e) {
      box.innerHTML = '<article class="card announcement"><p>公告加载失败，请稍后刷新；也可以打开应用内「官方公告」查看。</p></article>';
    }
  }

  loadRelease();
  loadAnnouncements();
})();
