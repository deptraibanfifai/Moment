// Run with node --test scripts/tests/camera_capabilities.cjs.
const test = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { runInNewContext } = require('node:vm');
const { join } = require('node:path');

for (const mode of ['missing', 'rejected']) {
  test('capture works when device enumeration is ' + mode, async () => {
    let stopped = false;
    const track = { stop() { stopped = true; } };
    const mediaDevices = {
      async getUserMedia(constraints) {
        assert.equal(constraints.audio, false);
        return { getVideoTracks: () => [track], getTracks: () => [track] };
      },
    };
    if (mode === 'rejected') {
      mediaDevices.enumerateDevices = async () => { throw Error('unavailable'); };
    }
    const window = { isSecureContext: true, addEventListener() {} };
    const document = { hidden: false, addEventListener() {} };
    runInNewContext(readFileSync(join(__dirname, '../../frontend/web/media.js'), 'utf8'), {
      window, document, navigator: { mediaDevices },
    });
    assert.equal(await window.momentMedia.start(true), 'ready');
    assert.equal(stopped, false);
    window.momentMedia.stop();
    assert.equal(stopped, true);
  });
}
