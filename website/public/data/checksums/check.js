(() => {
  'use strict';
  const copyStatus = document.getElementById('copy-status');
  document.querySelectorAll('[data-copy]').forEach(button => button.addEventListener('click', async () => {
    const hash = document.getElementById(button.dataset.copy);
    try {
      await navigator.clipboard.writeText(hash.textContent);
      copyStatus.textContent = 'SHA-256 已复制';
    } catch {
      const selection = window.getSelection();
      const range = document.createRange();
      range.selectNodeContents(hash);
      selection.removeAllRanges();
      selection.addRange(range);
      copyStatus.textContent = '请复制已选中的 SHA-256';
    }
  }));
  const input = document.getElementById('check-file');
  const status = document.getElementById('check-status');
  const actual = document.getElementById('actual-hash');
  input.addEventListener('change', async () => {
    const file = input.files[0];
    if (!file) return;
    actual.textContent = '';
    delete status.dataset.result;
    if (!crypto.subtle) { status.textContent = '当前浏览器不支持本地 SHA-256，请使用下方系统命令核对'; return; }
    if (file.size > 256 * 1024 * 1024) { status.textContent = '本次发布包均小于 256 MiB，请确认选择了原始 ZIP 或 APK'; return; }
    input.disabled = true;
    status.textContent = `正在本机计算 ${file.name}，请稍候`;
    try {
      const response = await fetch('/data/checksums/manifest.json', {cache:'no-cache'});
      if (!response.ok) throw new Error('Manifest unavailable');
      const manifest = await response.json();
      const buffer = await file.arrayBuffer();
      const digest = await crypto.subtle.digest('SHA-256', buffer);
      const hex = [...new Uint8Array(digest)].map(v => v.toString(16).padStart(2,'0')).join('');
      actual.textContent = hex;
      const match = manifest.files.find(item => item.sha256 === hex && item.bytes === file.size);
      status.dataset.result = match ? 'match' : 'mismatch';
      status.textContent = match ? `校验一致，与 v${match.version || manifest.version} ${match.platform} 正式发布包完全相同` : `校验不一致，所选文件与本页列出的发布包均不相同。请确认版本、文件类型和下载是否完成`;
    } catch {
      status.textContent = '未能完成校验，请使用下方系统命令核对';
    } finally { input.disabled = false; }
  });
})();
