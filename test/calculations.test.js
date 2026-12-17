import test from 'node:test';
import assert from 'node:assert/strict';
import { coverageSectorPoints, estimateBandwidthMbps, estimatePixelDensityPxM, estimateStorageTb } from '../src/calculations.js';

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

test('2D coverage sector follows camera heading and FOV', () => {
  const east = coverageSectorPoints({x_percent:50,y_percent:50,horizontal_fov:90,heading_deg:0,scene_width_m:8},{width_m:20,depth_m:12});
  const south = coverageSectorPoints({x_percent:50,y_percent:50,horizontal_fov:90,heading_deg:90,scene_width_m:8},{width_m:20,depth_m:12});
  assert.equal(east.length,22);
  const eastMiddle=east[Math.floor(east.length/2)];
  const southMiddle=south[Math.floor(south.length/2)];
  assert.ok(eastMiddle.x>500 && Math.abs(eastMiddle.y-300)<1);
  assert.ok(southMiddle.y>300 && Math.abs(southMiddle.x-500)<1);
});
