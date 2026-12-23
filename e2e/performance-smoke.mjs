const url = process.env.WEB_URL;
if (!url) throw new Error('WEB_URL must point to the locally served Flutter web build.');

const requestCount = Number(process.env.PERFORMANCE_REQUESTS || 100);
const concurrency = Number(process.env.PERFORMANCE_CONCURRENCY || 10);
const p95LimitMs = Number(process.env.PERFORMANCE_P95_LIMIT_MS || 5000);
const latencies = [];
const failures = [];

async function request(index) {
  const start = performance.now();
  try {
    const response = await fetch(url, { headers: { 'cache-control': 'no-cache' } });
    const latencyMs = performance.now() - start;
    if (!response.ok) failures.push(`request ${index}: HTTP ${response.status}`);
    latencies.push(latencyMs);
    await response.body?.cancel();
  } catch (error) {
    failures.push(`request ${index}: ${error.message}`);
  }
}

const warmup = await fetch(url);
await warmup.body?.cancel();
if (!warmup.ok) throw new Error(`Warmup request failed with HTTP ${warmup.status}`);

const totalStart = performance.now();
for (let start = 0; start < requestCount; start += concurrency) {
  const batch = Array.from({ length: Math.min(concurrency, requestCount - start) }, (_, index) => request(start + index + 1));
  await Promise.all(batch);
}

latencies.sort((a, b) => a - b);
const percentile95 = latencies[Math.max(0, Math.ceil(latencies.length * 0.95) - 1)] ?? 0;
const result = {
  target: url,
  requestCount,
  concurrency,
  successfulRequests: latencies.length - failures.length,
  failedRequests: failures.length,
  totalDurationMs: Math.round(performance.now() - totalStart),
  medianLatencyMs: Math.round(latencies[Math.floor(latencies.length / 2)] ?? 0),
  p95LatencyMs: Math.round(percentile95),
  p95LimitMs,
  failures,
  note: 'Local Flutter web shell smoke only; this is not a benchmark of the hosted Django API or production infrastructure.',
};
console.log(JSON.stringify(result, null, 2));

if (failures.length > 0 || percentile95 > p95LimitMs) {
  throw new Error(`Performance smoke failed: ${failures.length} request failures; p95 ${Math.round(percentile95)} ms (limit ${p95LimitMs} ms).`);
}
