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
