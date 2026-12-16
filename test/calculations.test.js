import test from 'node:test';
import assert from 'node:assert/strict';
import { estimateBandwidthMbps, estimatePixelDensityPxM, estimateStorageTb } from '../src/calculations.js';

test('bandwidth sums camera bitrates', () => {
  assert.equal(estimateBandwidthMbps([{bitrate_mbps:4},{bitrate_mbps:6.5}]), 10.5);
});

test('storage estimate respects each camera retention period', () => {
  assert.equal(estimateStorageTb([{bitrate_mbps:4,retention_days:30}]), 1.296);
  assert.equal(estimateStorageTb([{bitrate_mbps:4,retention_days:30},{bitrate_mbps:2,retention_days:15}]), 1.62);
});

test('pixel density approximates 16:9 horizontal pixel density', () => {
  assert.equal(Math.round(estimatePixelDensityPxM(4,12)), 222);
  assert.equal(estimatePixelDensityPxM(4,0), 0);
});
