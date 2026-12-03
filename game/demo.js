// 失谐周期 - 核心音频机制 Demo
// 实现双唱机错位叠放，验证"敲击落入空拍"的玩法

class AudioPlayer {
  constructor(id) {
    this.id = id;
    this.audio = null;
    this.playing = false;
    this.duration = 0;
    this.offset = 0; // 起始偏移（秒）

    this.vinylEl = document.getElementById(`vinyl${id}`);
    this.fillEl = document.getElementById(`fill${id}`);
    this.handleEl = document.getElementById(`handle${id}`);
    this.timeEl = document.getElementById(`time${id}`);
    this.progressBar = document.getElementById(`progress${id}`);

    this.setupControls();
    this.setupProgressBar();
  }

  setupControls() {
    document.getElementById(`play${this.id}`).onclick = () => this.play();
    document.getElementById(`pause${this.id}`).onclick = () => this.pause();
    document.getElementById(`reset${this.id}`).onclick = () => this.reset();
  }

  setupProgressBar() {
    let dragging = false;

    const updateProgress = (e) => {
      const rect = this.progressBar.getBoundingClientRect();
      const x = Math.max(0, Math.min(e.clientX - rect.left, rect.width));
      const percent = x / rect.width;
      if (this.audio) {
        this.audio.currentTime = percent * this.duration;
      }
    };

    this.progressBar.addEventListener('mousedown', (e) => {
      dragging = true;
      updateProgress(e);
    });

    document.addEventListener('mousemove', (e) => {
      if (dragging) updateProgress(e);
    });

    document.addEventListener('mouseup', () => {
      dragging = false;
    });
  }

  async loadAudio(url) {
    this.audio = new Audio(url);
    this.audio.preload = 'auto';

    return new Promise((resolve) => {
      this.audio.addEventListener('loadedmetadata', () => {
        this.duration = this.audio.duration;
        this.updateTimeDisplay();
        resolve();
      });

      this.audio.addEventListener('timeupdate', () => {
        this.updateProgress();
        this.updateTimeDisplay();
      });

      this.audio.addEventListener('ended', () => {
        this.playing = false;
        this.vinylEl.classList.remove('spinning');
      });
    });
  }

  play() {
    if (this.audio) {
      this.audio.play();
      this.playing = true;
      this.vinylEl.classList.add('spinning');
    }
  }

  pause() {
    if (this.audio) {
      this.audio.pause();
      this.playing = false;
      this.vinylEl.classList.remove('spinning');
    }
  }

  reset() {
    if (this.audio) {
      this.audio.currentTime = 0;
      this.pause();
    }
  }

  getCurrentTime() {
    return this.audio ? this.audio.currentTime : 0;
  }

  updateProgress() {
    if (!this.audio || this.duration === 0) return;
    const percent = (this.audio.currentTime / this.duration) * 100;
    this.fillEl.style.width = `${percent}%`;
    this.handleEl.style.left = `${percent}%`;
  }

  updateTimeDisplay() {
    const current = this.formatTime(this.getCurrentTime());
    const total = this.formatTime(this.duration);
    this.timeEl.textContent = `${current} / ${total}`;
  }

  formatTime(seconds) {
    const mins = Math.floor(seconds / 60);
    const secs = Math.floor(seconds % 60);
    return `${mins}:${secs.toString().padStart(2, '0')}`;
  }
}

// 生成音频（因为没有真实音频文件，用 Web Audio API 合成）
class AudioGenerator {
  constructor() {
    this.ctx = new (window.AudioContext || window.webkitAudioContext)();
  }

  // 生成唱片A：简单旋律，第17秒有明显停顿
  generateRecordA() {
    const duration = 30;
    const sampleRate = this.ctx.sampleRate;
    const buffer = this.ctx.createBuffer(2, duration * sampleRate, sampleRate);

    const leftChannel = buffer.getChannelData(0);
    const rightChannel = buffer.getChannelData(1);

    // C大调五声音阶旋律：C D E G A
    const scale = [261.63, 293.66, 329.63, 392.00, 440.00];
    const bpm = 80;
    const beatDuration = 60 / bpm; // 0.75秒/拍

    // 旋律：4小节重复，第17秒处留空
    for (let i = 0; i < duration * sampleRate; i++) {
      const t = i / sampleRate;
      const beat = Math.floor(t / beatDuration) % 16;

      let sample = 0;

      // 17-17.5秒：完全静默（停顿）
      if (t >= 17 && t < 17.5) {
        sample = 0;
      } else {
        // 简单旋律模式
        const pattern = [0, 2, 4, 2, 0, 4, 3, 0, 2, 4, 3, 2, 0, 0, 0, 0];
        const noteIndex = pattern[beat];
        const freq = scale[noteIndex];

        // 正弦波 + 包络
        const phase = 2 * Math.PI * freq * t;
        const envelope = Math.max(0, 1 - ((t % beatDuration) / beatDuration) * 2);
        sample = Math.sin(phase) * envelope * 0.3;
      }

      leftChannel[i] = sample;
      rightChannel[i] = sample;
    }

    return buffer;
  }

  // 生成唱片B：雨声 + 第23秒处有三次敲击
  generateRecordB() {
    const duration = 30;
    const sampleRate = this.ctx.sampleRate;
    const buffer = this.ctx.createBuffer(2, duration * sampleRate, sampleRate);

    const leftChannel = buffer.getChannelData(0);
    const rightChannel = buffer.getChannelData(1);

    // 白噪音（雨声）
    for (let i = 0; i < duration * sampleRate; i++) {
      const rain = (Math.random() * 2 - 1) * 0.1;
      leftChannel[i] = rain;
      rightChannel[i] = rain;
    }

    // 敲击声：23.0s, 23.375s, 23.75s（短、短、长）
    const knockTimes = [
      { time: 23.0, duration: 0.05 },
      { time: 23.375, duration: 0.05 },
      { time: 23.75, duration: 0.12 }
    ];

    knockTimes.forEach(knock => {
      const startSample = Math.floor(knock.time * sampleRate);
      const knockLength = Math.floor(knock.duration * sampleRate);

      for (let i = 0; i < knockLength; i++) {
        const t = i / knockLength;
        const envelope = Math.exp(-t * 8); // 快速衰减
        const freq = 250 + Math.random() * 100; // 木质敲击音
        const sample = Math.sin(2 * Math.PI * freq * t) * envelope * 0.6;

        const idx = startSample + i;
        if (idx < leftChannel.length) {
          leftChannel[idx] += sample;
          rightChannel[idx] += sample;
        }
      }
    });

    return buffer;
  }

  bufferToWav(buffer) {
    const length = buffer.length * buffer.numberOfChannels * 2;
    const arrayBuffer = new ArrayBuffer(44 + length);
    const view = new DataView(arrayBuffer);
    const channels = [];
    let offset = 0;
    let pos = 0;

    // WAV header
    const setString = (str) => {
      for (let i = 0; i < str.length; i++) {
        view.setUint8(pos++, str.charCodeAt(i));
      }
    };

    setString('RIFF');
    view.setUint32(pos, 36 + length, true); pos += 4;
    setString('WAVE');
    setString('fmt ');
    view.setUint32(pos, 16, true); pos += 4;
    view.setUint16(pos, 1, true); pos += 2;
    view.setUint16(pos, buffer.numberOfChannels, true); pos += 2;
    view.setUint32(pos, buffer.sampleRate, true); pos += 4;
    view.setUint32(pos, buffer.sampleRate * 4, true); pos += 4;
    view.setUint16(pos, 4, true); pos += 2;
    view.setUint16(pos, 16, true); pos += 2;
    setString('data');
    view.setUint32(pos, length, true); pos += 4;

    // Interleave samples
    for (let i = 0; i < buffer.numberOfChannels; i++) {
      channels.push(buffer.getChannelData(i));
    }

    for (let i = 0; i < buffer.length; i++) {
      for (let channel = 0; channel < buffer.numberOfChannels; channel++) {
        const sample = Math.max(-1, Math.min(1, channels[channel][i]));
        view.setInt16(pos, sample < 0 ? sample * 0x8000 : sample * 0x7FFF, true);
        pos += 2;
      }
    }

    return new Blob([arrayBuffer], { type: 'audio/wav' });
  }
}

// 主程序
class Game {
  constructor() {
    this.playerA = new AudioPlayer('A');
    this.playerB = new AudioPlayer('B');
    this.statusEl = document.getElementById('statusText');
    this.unlocked = false;

    this.init();
  }

  async init() {
    this.statusEl.innerHTML = '正在生成音频...';

    const gen = new AudioGenerator();

    // 生成并加载音频
    const bufferA = gen.generateRecordA();
    const bufferB = gen.generateRecordB();

    const blobA = gen.bufferToWav(bufferA);
    const blobB = gen.bufferToWav(bufferB);

    const urlA = URL.createObjectURL(blobA);
    const urlB = URL.createObjectURL(blobB);

    await this.playerA.loadAudio(urlA);
    await this.playerB.loadAudio(urlB);

    this.statusEl.innerHTML = `
      <strong>任务目标：</strong>让"雨中的敲击"落入"旋律的停顿"<br><br>
      <span style="color: var(--text-dim)">
      提示：唱片A在第17秒有明显停顿，唱片B在第23秒有三次敲击。<br>
      试着把唱片B拖到合适的位置，然后同时播放两张唱片...
      </span>
    `;

    // 每帧检查对齐状态
    setInterval(() => this.checkAlignment(), 100);
  }

  checkAlignment() {
    if (!this.playerA.playing || !this.playerB.playing || this.unlocked) return;

    const timeA = this.playerA.getCurrentTime();
    const timeB = this.playerB.getCurrentTime();

    // 唱片A的停顿：17.0 - 17.5秒
    // 唱片B的敲击：23.0, 23.375, 23.75秒
    // 目标：当timeA在17-17.5之间时，timeB应该在23-24之间

    const pauseStart = 17.0;
    const pauseEnd = 17.5;
    const knockStart = 23.0;
    const knockEnd = 24.0;

    // 计算相对偏移
    const offsetDiff = timeA - timeB;
    const targetOffset = pauseStart - knockStart; // -6秒

    // 允许±0.5秒误差
    if (Math.abs(offsetDiff - targetOffset) < 0.5) {
      // 检查是否真的在关键时刻
      if (timeA >= pauseStart && timeA <= pauseEnd) {
        this.unlock();
      }
    }
  }

  unlock() {
    if (this.unlocked) return;
    this.unlocked = true;

    this.statusEl.innerHTML = `
      <div class="success">✓ 解谜成功！</div><br>
      当敲击声落入停顿中，两段看似无关的录音突然产生了联系...<br><br>
      <span style="color: var(--text-dim)">
      这就是《失谐周期》的核心玩法：通过调整、叠放、比对不同的录音，
      找到它们之间隐藏的关联，拼出完整的记忆。
      </span>
    `;

    // 视觉反馈
    document.querySelectorAll('.vinyl').forEach(el => {
      el.style.boxShadow = 'inset 0 0 20px rgba(110, 231, 183, 0.4), 0 0 40px rgba(110, 231, 183, 0.2)';
    });
  }
}

// 启动
window.addEventListener('load', () => {
  new Game();
});
