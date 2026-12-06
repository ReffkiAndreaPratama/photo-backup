/* Photo Backup - unggah dari galeri HP */
(function () {
  'use strict';

  const $ = (sel) => document.querySelector(sel);
  const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  }[c]));

  function fmtBytes(n) {
    n = Number(n) || 0;
    if (n < 1024 * 1024) return (n / 1024).toFixed(0) + ' KB';
    if (n < 1024 * 1024 * 1024) return (n / 1024 / 1024).toFixed(1) + ' MB';
    return (n / 1024 / 1024 / 1024).toFixed(2) + ' GB';
  }

  let toastTimer = null;
  function toast(message, isError) {
    const el = $('#toast');
    el.textContent = message;
    el.classList.toggle('error', !!isError);
    el.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('show'), 2600);
  }

  const dropzone = $('#dropzone');
  const fileInput = $('#fileInput');
  const uploadList = $('#uploadList');

  ['dragenter', 'dragover'].forEach((ev) => dropzone.addEventListener(ev, (e) => {
    e.preventDefault();
    dropzone.classList.add('over');
  }));
  ['dragleave', 'drop'].forEach((ev) => dropzone.addEventListener(ev, (e) => {
    e.preventDefault();
    dropzone.classList.remove('over');
  }));
  dropzone.addEventListener('drop', (e) => {
    if (e.dataTransfer && e.dataTransfer.files.length) uploadFiles([...e.dataTransfer.files]);
  });
  fileInput.addEventListener('change', () => {
    if (fileInput.files.length) uploadFiles([...fileInput.files]);
    fileInput.value = '';
  });

  function uploadOne(file) {
    return new Promise((resolve) => {
      const item = document.createElement('div');
      item.className = 'upload-item';
      item.innerHTML = `<span class="name">${esc(file.name)}</span><span class="status">mengirim…</span>`;
      uploadList.prepend(item);

      const when = file.lastModified ? new Date(file.lastModified) : new Date();
      const date = when.getFullYear() + '-' + String(when.getMonth() + 1).padStart(2, '0') + '-' + String(when.getDate()).padStart(2, '0');
      const params = new URLSearchParams({ name: file.name, date });

      const xhr = new XMLHttpRequest();
      xhr.open('PUT', '/api/photos?' + params.toString());
      xhr.onload = () => {
        let data = {};
        try { data = JSON.parse(xhr.responseText); } catch (err) { /* diabaikan */ }
        if (xhr.status >= 200 && xhr.status < 300 && data.ok) {
          if (data.duplicate) {
            item.classList.add('dup');
            item.querySelector('.status').textContent = 'duplikat, dilewati';
          } else {
            item.classList.add('saved');
            item.querySelector('.status').textContent = 'tersimpan';
          }
          resolve(true);
        } else {
          item.classList.add('fail');
          item.querySelector('.status').textContent = 'gagal';
          toast(data.message || ('Upload gagal: ' + file.name), true);
          resolve(false);
        }
      };
      xhr.onerror = () => {
        item.classList.add('fail');
        item.querySelector('.status').textContent = 'gagal';
        toast('Koneksi terputus saat mengunggah ' + file.name, true);
        resolve(false);
      };
      xhr.send(file);
    });
  }

  let busy = false;
  async function uploadFiles(files) {
    if (busy) { toast('Masih mengunggah, tunggu sebentar…', true); return; }
    busy = true;
    let saved = 0;
    let dup = 0;
    for (const file of files) {
      const item = await uploadOne(file);
      if (item) saved++;
    }
    busy = false;
    if (saved) toast(files.length + ' file diproses');
    loadStats();
  }

  async function loadStats() {
    try {
      const data = await fetch('/api/stats', { cache: 'no-store' }).then((r) => r.json());
      const target = $('#stats');
      if (!data.totalCount) {
        target.innerHTML = '<p class="empty">Belum ada foto tersimpan.</p>';
        return;
      }
      const maxBytes = Math.max(...data.months.map((m) => m.bytes), 1);
      target.innerHTML =
        `<div class="stat-total">${data.totalCount} file · ${fmtBytes(data.totalBytes)} <small>di ${esc(data.root)}</small></div>` +
        data.months.map((m) => `
          <div class="month-row">
            <div class="month-head"><span>${esc(m.month)}</span><span class="sz">${m.count} file · ${fmtBytes(m.bytes)}</span></div>
            <div class="bar-track"><div class="bar-fill" style="width:${Math.round(m.bytes / maxBytes * 100)}%"></div></div>
          </div>`).join('');
    } catch (err) {
      $('#stats').innerHTML = '<p class="empty">Gagal memuat statistik.</p>';
    }
  }

  $('#refreshStatsBtn').addEventListener('click', loadStats);

  function tickClock() {
    const now = new Date();
    $('#clock').textContent = String(now.getHours()).padStart(2, '0') + ':' + String(now.getMinutes()).padStart(2, '0');
  }

  tickClock();
  setInterval(tickClock, 15000);
  loadStats();
})();
