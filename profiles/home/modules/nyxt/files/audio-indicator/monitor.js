(() => {
  if (window.__nyxtAudioMonitor || location.protocol === 'nyxt:') return;
  window.__nyxtAudioMonitor = true;

  const frameId = Math.random().toString(36).slice(2) + Date.now().toString(36);
  const activeMedia = new Set();
  const watchedMedia = new WeakSet();
  const watchedStreams = new WeakSet();
  const watchedTracks = new WeakSet();
  const watchedCtx = new WeakSet();
  const connectedCtx = new WeakSet();
  const activeNodes = new Map();
  const activeStreams = new Map();
  let lastState = false;

  const isOnlineCtx = (ctx) =>
    Boolean(ctx) && !(typeof OfflineAudioContext !== 'undefined' && ctx instanceof OfflineAudioContext);

  const hasLiveAudioTrack = (stream) =>
    Boolean(stream?.getAudioTracks?.().some((t) => t.enabled && !t.muted && t.readyState === 'live'));

  const hasMediaAudio = (el) => {
    if (!el || el.paused || el.ended || el.muted || el.volume === 0 || el.error || el.readyState < 2) {
      return false;
    }
    if (el.srcObject && typeof el.srcObject.getAudioTracks === 'function') {
      return hasLiveAudioTrack(el.srcObject);
    }
    if (el.localName === 'video' && typeof el.webkitAudioDecodedByteCount === 'number') {
      return el.webkitAudioDecodedByteCount > 0;
    }
    return true;
  };

  const hasWebAudio = () => {
    for (const [ctx, nodes] of activeNodes) {
      if (ctx.state === 'running' && connectedCtx.has(ctx) && nodes.size > 0) return true;
    }
    for (const [ctx, streams] of activeStreams) {
      if (ctx.state === 'running' && connectedCtx.has(ctx)) {
        for (const stream of streams.values()) {
          if (hasLiveAudioTrack(stream)) return true;
        }
      }
    }
    return false;
  };

  const computePlaying = () => {
    for (const el of activeMedia) {
      if (hasMediaAudio(el)) return true;
    }
    return hasWebAudio();
  };

  const sendState = (playing) => {
    window.cefQuery?.({
      request: JSON.stringify({ kind: 'hover', url: '!audio:' + (playing ? '1:' : '0:') + frameId }),
    });
  };

  const report = () => {
    const playing = computePlaying();
    if (playing === lastState) return;
    lastState = playing;
    sendState(playing);
  };

  const pruneStreams = () => {
    for (const [ctx, streams] of activeStreams) {
      for (const [node, stream] of streams) {
        if (!stream.getAudioTracks?.().some((t) => t.readyState === 'live')) {
          streams.delete(node);
        }
      }
      if (streams.size === 0) activeStreams.delete(ctx);
    }
  };

  const watchTrack = (track) => {
    if (!track || track.kind !== 'audio' || watchedTracks.has(track)) return;
    watchedTracks.add(track);
    track.addEventListener('mute', report);
    track.addEventListener('unmute', report);
    track.addEventListener(
      'ended',
      () => {
        pruneStreams();
        report();
      },
      { once: true },
    );
  };

  const watchStream = (stream) => {
    if (!stream || typeof stream.getAudioTracks !== 'function') return;
    for (const track of stream.getAudioTracks()) {
      watchTrack(track);
    }
    if (watchedStreams.has(stream)) return;
    watchedStreams.add(stream);
    stream.addEventListener?.('addtrack', (e) => {
      watchTrack(e.track);
      report();
    });
    stream.addEventListener?.('removetrack', report);
  };

  const syncMedia = (el) => {
    if (!el || !(el instanceof HTMLMediaElement)) return;
    if (el.srcObject && typeof el.srcObject.getAudioTracks === 'function') {
      watchStream(el.srcObject);
    }
    if (el.paused || el.ended || el.error) activeMedia.delete(el);
    else activeMedia.add(el);
    report();
  };

  const mediaEvents = ['play', 'playing', 'pause', 'ended', 'emptied', 'abort', 'error', 'volumechange', 'waiting'];

  const watchMedia = (el) => {
    if (!el || !(el instanceof HTMLMediaElement) || watchedMedia.has(el)) return;
    watchedMedia.add(el);
    for (const ev of mediaEvents) {
      el.addEventListener(ev, () => syncMedia(el));
    }
    if (el.localName === 'video') {
      el.addEventListener('timeupdate', () => {
        if (!lastState && activeMedia.has(el)) report();
      });
    }
  };

  const origPlay = HTMLMediaElement.prototype.play;
  HTMLMediaElement.prototype.play = function (...args) {
    try {
      watchMedia(this);
    } catch {}
    return origPlay.apply(this, args);
  };

  for (const ev of mediaEvents) {
    document.addEventListener(
      ev,
      (e) => {
        if (e.target instanceof HTMLMediaElement) {
          watchMedia(e.target);
          syncMedia(e.target);
        }
      },
      true,
    );
  }

  const watchCtx = (ctx) => {
    if (!isOnlineCtx(ctx) || watchedCtx.has(ctx)) return;
    watchedCtx.add(ctx);
    ctx.addEventListener('statechange', () => {
      if (ctx.state === 'closed') {
        activeNodes.delete(ctx);
        activeStreams.delete(ctx);
      }
      report();
    });
  };

  const trackNode = (node) => {
    const ctx = node?.context;
    if (!isOnlineCtx(ctx)) return false;
    watchCtx(ctx);
    let set = activeNodes.get(ctx);
    if (!set) {
      set = new Set();
      activeNodes.set(ctx, set);
    }
    if (set.has(node)) return false;
    set.add(node);
    report();
    return true;
  };

  const untrackNode = (node) => {
    const ctx = node?.context;
    if (!ctx) return;
    let changed = false;
    const set = activeNodes.get(ctx);
    if (set?.delete(node)) {
      if (set.size === 0) activeNodes.delete(ctx);
      changed = true;
    }
    const streams = activeStreams.get(ctx);
    if (streams?.delete(node)) {
      if (streams.size === 0) activeStreams.delete(ctx);
      changed = true;
    }
    if (changed) report();
  };

  if (typeof AudioNode !== 'undefined') {
    const origConnect = AudioNode.prototype.connect;
    AudioNode.prototype.connect = function (dest, ...rest) {
      const result = origConnect.call(this, dest, ...rest);
      try {
        const ctx = this.context;
        if (isOnlineCtx(ctx)) {
          watchCtx(ctx);
          let changed = false;
          if (dest === ctx.destination && !connectedCtx.has(ctx)) {
            connectedCtx.add(ctx);
            changed = true;
          }
          if (typeof AudioWorkletNode !== 'undefined' && this instanceof AudioWorkletNode && trackNode(this)) {
            this.addEventListener('processorerror', () => untrackNode(this), { once: true });
          } else if (changed) {
            report();
          }
        }
      } catch {}
      return result;
    };

    const origDisconnect = AudioNode.prototype.disconnect;
    AudioNode.prototype.disconnect = function (...args) {
      const result = origDisconnect.apply(this, args);
      try {
        if (args.length === 0) untrackNode(this);
      } catch {}
      return result;
    };
  }

  const patchStart = (proto) => {
    if (!proto || !Object.prototype.hasOwnProperty.call(proto, 'start')) return;
    const origStart = proto.start;
    proto.start = function (...args) {
      const result = origStart.apply(this, args);
      try {
        if (!(typeof ConstantSourceNode !== 'undefined' && this instanceof ConstantSourceNode) && trackNode(this)) {
          this.addEventListener('ended', () => untrackNode(this), { once: true });
        }
      } catch {}
      return result;
    };
  };

  if (typeof AudioScheduledSourceNode !== 'undefined') patchStart(AudioScheduledSourceNode.prototype);
  if (typeof AudioBufferSourceNode !== 'undefined') patchStart(AudioBufferSourceNode.prototype);
  if (typeof OscillatorNode !== 'undefined') patchStart(OscillatorNode.prototype);

  const BaseCtx = typeof AudioContext !== 'undefined' ? AudioContext : window.webkitAudioContext;
  if (BaseCtx?.prototype.createMediaStreamSource) {
    const origCreate = BaseCtx.prototype.createMediaStreamSource;
    BaseCtx.prototype.createMediaStreamSource = function (stream) {
      const node = origCreate.call(this, stream);
      try {
        if (isOnlineCtx(this) && stream) {
          watchCtx(this);
          let map = activeStreams.get(this);
          if (!map) {
            map = new Map();
            activeStreams.set(this, map);
          }
          map.set(node, stream);
          watchStream(stream);
          report();
        }
      } catch {}
      return node;
    };
  }

  const scanMedia = () => {
    for (const el of document.querySelectorAll('audio, video')) {
      watchMedia(el);
      syncMedia(el);
    }
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', scanMedia, { once: true });
  } else {
    scanMedia();
  }

  window.addEventListener('pagehide', () => {
    if (lastState) {
      lastState = false;
      sendState(false);
    }
  });
  window.addEventListener('pageshow', report);
})();
