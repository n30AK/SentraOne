// Planning estimates only; validate codecs, scene geometry and RAID/overhead before procurement.
export function estimateBandwidthMbps(cameras) {
  return cameras.reduce((sum, camera) => sum + Number(camera.bitrate_mbps || 0), 0);
}

export function estimateStorageTb(cameras) {
  // Mbps × 10.8 GB/day × retention days, decimal TB; excludes RAID, filesystem and safety margin.
  const gb = cameras.reduce((sum, camera) => sum + Number(camera.bitrate_mbps || 0) * Number(camera.retention_days || 0) * 10.8, 0);
  return gb / 1000;
}

export function estimatePixelDensityPxM(resolutionMpx, sceneWidthM) {
  const mpx = Number(resolutionMpx);
  const width = Number(sceneWidthM);
  if (!Number.isFinite(mpx) || !Number.isFinite(width) || mpx <= 0 || width <= 0) return 0;
  // Approximate horizontal pixel count assuming a 16:9 sensor image.
  return Math.sqrt(mpx * 1_000_000 * (16 / 9)) / width;
}

export function coverageSectorPoints(camera, plan, segments = 20) {
  const centerX = Number(camera.x_percent) * 10;
  const centerY = Number(camera.y_percent) * 6;
  const fov = Math.min(178, Math.max(1, Number(camera.horizontal_fov) || 90));
  const half = fov * Math.PI / 360;
  const heading = (Number(camera.heading_deg) || 0) * Math.PI / 180;
  const width = Number(plan?.width_m || 20);
  const depth = Number(plan?.depth_m || 15);
  const range = Math.min(Math.hypot(width, depth), Number(camera.scene_width_m || 12) / (2 * Math.tan(half)));
  const radiusX = range * 1000 / width;
  const radiusY = range * 600 / depth;
  const points = [{ x: centerX, y: centerY }];
  for (let i = 0; i <= segments; i++) {
    const angle = heading - half + (2 * half * i / segments);
    points.push({ x: centerX + radiusX * Math.cos(angle), y: centerY + radiusY * Math.sin(angle) });
  }
  return points;
}
